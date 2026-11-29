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

final class _ReceptionistStorageTests: SingleClusterSystemXCTestCase {
    func test_removeRegistration_shouldKeepNodeKeyRelationWhileOtherActorsOnNodeRemain() throws {
        let storage = Receptionist.Storage()
        let key = _Reception.Key(_ActorRef<String>.self, id: "test").asAnyKey
        let refA: _ActorRef<String> = try system._spawn(.anonymous, .receiveMessage { _ in .same })
        let refB: _ActorRef<String> = try system._spawn(.anonymous, .receiveMessage { _ in .same })
        let node = try XCTUnwrap(refA.id.node)

        _ = storage.addRegistration(key: key, ref: refA.asAddressable)
        _ = storage.addRegistration(key: key, ref: refB.asAddressable)

        _ = storage.removeRegistration(key: key, ref: refA.asAddressable)
        storage._registeredKeysByNode[node]?.shouldEqual([key])

        _ = storage.removeRegistration(key: key, ref: refB.asAddressable)
        storage._registeredKeysByNode[node].shouldBeNil()
    }
}
