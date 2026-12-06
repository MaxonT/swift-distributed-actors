//===----------------------------------------------------------------------===//
//
// This source file is part of the Swift Distributed Actors open source project
//
// Copyright (c) 2018-2026 Apple Inc. and the Swift Distributed Actors project authors
// Licensed under Apache License v2.0
//
// See LICENSE.txt for license information
// See CONTRIBUTORS.txt for the list of Swift Distributed Actors project authors
//
// SPDX-License-Identifier: Apache-2.0
//
//===----------------------------------------------------------------------===//

import Logging
import XCTest

@testable import DistributedCluster

/// Covers the per (node, key) registration count kept by `Receptionist.Storage` (see `_registeredKeysByNode`).
final class ReceptionistNodeRelationTests: XCTestCase {
    private let node = Cluster.Node(systemName: "ReceptionistNodeRelationTests", host: "127.0.0.1", port: 7337, nid: .random())
    private lazy var key = AnyReceptionKey(_Reception.Key<_ActorRef<String>>())

    private func ref(_ name: String) throws -> _AddressableActorRef {
        let id = try ActorID(local: self.node, path: ActorPath._user.appending(name), incarnation: ActorIncarnation(1))
        return _ActorRef<Never>(.deadLetters(.init(Logger(label: "ReceptionistNodeRelationTests"), id: id, system: nil))).asAddressable
    }

    func test_registeredKeysByNode_countsEachRegistrationUnderKeyAndNode() throws {
        let storage = Receptionist.Storage()
        let a = try self.ref("a")
        let b = try self.ref("b")

        XCTAssertTrue(storage.addRegistration(key: self.key, ref: a))
        XCTAssertTrue(storage.addRegistration(key: self.key, ref: b))
        // registering the same ref again is not a new registration and must not inflate the count
        XCTAssertFalse(storage.addRegistration(key: self.key, ref: a))
        XCTAssertEqual(storage._registeredKeysByNode[self.node]?[self.key], 2)

        _ = storage.removeRegistration(key: self.key, ref: a)
        XCTAssertEqual(storage._registeredKeysByNode[self.node]?[self.key], 1, "one registration is left on the node")

        _ = storage.removeRegistration(key: self.key, ref: b)
        XCTAssertNil(storage._registeredKeysByNode[self.node]?[self.key], "the key is pruned once the count reaches zero")
        XCTAssertNil(storage._registeredKeysByNode[self.node], "the node is pruned once it has no keys left")
    }

    func test_registeredKeysByNode_removingAnUnknownRefDoesNotDecrement() throws {
        let storage = Receptionist.Storage()
        let a = try self.ref("a")
        let unknown = try self.ref("unknown")

        XCTAssertTrue(storage.addRegistration(key: self.key, ref: a))
        _ = storage.removeRegistration(key: self.key, ref: unknown)
        XCTAssertEqual(storage._registeredKeysByNode[self.node]?[self.key], 1)
    }

    func test_registeredKeysByNode_terminatedActorDecrementsItsCount() throws {
        let storage = Receptionist.Storage()
        let a = try self.ref("a")
        let b = try self.ref("b")

        XCTAssertTrue(storage.addRegistration(key: self.key, ref: a))
        XCTAssertTrue(storage.addRegistration(key: self.key, ref: b))

        let removal = storage.removeFromKeyMappings(a)
        XCTAssertEqual(removal.registeredUnderKeys, [self.key])
        XCTAssertEqual(storage._registeredKeysByNode[self.node]?[self.key], 1)
    }

    func test_registeredKeysByNode_pruneNodeDropsTheWholeNodeEntry() throws {
        let storage = Receptionist.Storage()
        let a = try self.ref("a")

        XCTAssertTrue(storage.addRegistration(key: self.key, ref: a))
        _ = storage.pruneNode(self.node)

        XCTAssertNil(storage._registeredKeysByNode[self.node])
        XCTAssertNil(storage.registrations(forKey: self.key))
    }
}
