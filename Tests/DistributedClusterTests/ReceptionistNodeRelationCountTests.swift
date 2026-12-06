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
import XCTest

@testable import DistributedCluster

final class ReceptionistNodeRelationCountTests: SingleClusterSystemXCTestCase {
    func test_storage_keepsKeyNodeRelationWhileRegistrationsRemainOnNode() throws {
        let storage = Receptionist.Storage()
        let key = AnyReceptionKey(_Reception.Key(String.self, id: "counted"))
        let refA: _ActorRef<String> = try system._spawn(.anonymous, .receiveMessage { _ in .same })
        let refB: _ActorRef<String> = try system._spawn(.anonymous, .receiveMessage { _ in .same })
        let node = try XCTUnwrap(refA.id.node)

        XCTAssertTrue(storage.addRegistration(key: key, ref: refA.asAddressable))
        XCTAssertTrue(storage.addRegistration(key: key, ref: refB.asAddressable))

        _ = storage.removeRegistration(key: key, ref: refA.asAddressable)
        XCTAssertNotNil(
            storage._registeredKeysByNode[node],
            "one registration under the key is still on the node, so the key/node relation must stay"
        )
    }

    func test_storage_dropsKeyNodeRelationWhenLastRegistrationOnNodeIsRemoved() throws {
        let storage = Receptionist.Storage()
        let key = AnyReceptionKey(_Reception.Key(String.self, id: "counted"))
        let refA: _ActorRef<String> = try system._spawn(.anonymous, .receiveMessage { _ in .same })
        let refB: _ActorRef<String> = try system._spawn(.anonymous, .receiveMessage { _ in .same })
        let node = try XCTUnwrap(refA.id.node)

        XCTAssertTrue(storage.addRegistration(key: key, ref: refA.asAddressable))
        XCTAssertTrue(storage.addRegistration(key: key, ref: refB.asAddressable))
        // registering the same ref twice must not inflate the count
        XCTAssertFalse(storage.addRegistration(key: key, ref: refB.asAddressable))

        _ = storage.removeRegistration(key: key, ref: refA.asAddressable)
        _ = storage.removeRegistration(key: key, ref: refB.asAddressable)

        XCTAssertNil(
            storage._registeredKeysByNode[node],
            "no registration is left on the node, so the key/node relation must be pruned"
        )
    }
}
