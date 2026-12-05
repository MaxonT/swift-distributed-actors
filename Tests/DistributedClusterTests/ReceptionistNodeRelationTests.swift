//===----------------------------------------------------------------------===//
//
// This source file is part of the Swift Distributed Actors open source project
//
// Copyright (c) 2018-2019 Apple Inc. and the Swift Distributed Actors project authors
// Licensed under Apache License v2.0
//
// See LICENSE.txt for license information
// See CONTRIBUTORS.txt for the list of Swift Distributed Actors project authors
//
// SPDX-License-Identifier: Apache-2.0
//
//===----------------------------------------------------------------------===//

import DistributedActorsTestKit
import Logging
import XCTest

@testable import DistributedCluster

final class ReceptionistNodeRelationTests: XCTestCase {
    private let remoteNode = Cluster.Node(systemName: "remote", host: "127.0.0.1", port: 1234, nid: Cluster.Node.ID(11111))

    private func remoteRef(_ name: String) throws -> _AddressableActorRef {
        let id = try ActorID(remote: self.remoteNode, path: ActorPath._user.appending(name), incarnation: ActorIncarnation(8888))
        return _ActorRef<Never>(.deadLetters(.init(Logger(label: ""), id: id, system: nil))).asAddressable
    }

    /// Two registrations under the same key on the same node: the key/node relation must survive removing one of them,
    /// and be dropped only once the last one is gone (issue #520: the relation used to be kept forever).
    func test_storage_keyNodeRelation_shouldBeDroppedOnlyAfterLastRegistrationOnNodeIsRemoved() throws {
        let storage = Receptionist.Storage()
        let key = AnyReceptionKey(_Reception.Key(_ActorRef<String>.self, id: "relation-test"))
        let first = try self.remoteRef("first")
        let second = try self.remoteRef("second")

        XCTAssertTrue(storage.addRegistration(key: key, ref: first))
        XCTAssertTrue(storage.addRegistration(key: key, ref: second))
        XCTAssertEqual(storage._registeredKeysByNode[self.remoteNode]?[key], 2)

        _ = storage.removeRegistration(key: key, ref: first)
        XCTAssertEqual(storage._registeredKeysByNode[self.remoteNode]?[key], 1)

        _ = storage.removeRegistration(key: key, ref: second)
        XCTAssertNil(storage._registeredKeysByNode[self.remoteNode])
    }

    /// A duplicate registration of the same ref must not count twice, or the relation would never reach zero.
    func test_storage_keyNodeRelation_shouldNotCountDuplicateRegistrations() throws {
        let storage = Receptionist.Storage()
        let key = AnyReceptionKey(_Reception.Key(_ActorRef<String>.self, id: "duplicate-test"))
        let ref = try self.remoteRef("same")

        XCTAssertTrue(storage.addRegistration(key: key, ref: ref))
        XCTAssertFalse(storage.addRegistration(key: key, ref: ref))
        XCTAssertEqual(storage._registeredKeysByNode[self.remoteNode]?[key], 1)

        _ = storage.removeRegistration(key: key, ref: ref)
        XCTAssertNil(storage._registeredKeysByNode[self.remoteNode])
    }

    /// Pruning a node (it went away) removes every registration hosted there, so its relation must go too.
    func test_storage_pruneNode_shouldDropKeyNodeRelationsOfThatNode() throws {
        let storage = Receptionist.Storage()
        let key = AnyReceptionKey(_Reception.Key(_ActorRef<String>.self, id: "prune-test"))
        _ = storage.addRegistration(key: key, ref: try self.remoteRef("a"))
        _ = storage.addRegistration(key: key, ref: try self.remoteRef("b"))
        XCTAssertEqual(storage._registeredKeysByNode[self.remoteNode]?[key], 2)

        _ = storage.pruneNode(self.remoteNode)

        XCTAssertNil(storage._registeredKeysByNode[self.remoteNode])
        XCTAssertNil(storage.registrations(forKey: key))
    }
}
