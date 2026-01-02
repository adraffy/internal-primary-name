// SPDX-License-Identifier: MIT
pragma solidity >=0.8.13;

import {LibMerkle, RLP, Memory, NULL_HASH} from "../src/LibMerkle.sol";

contract MerkleTester {
    function verifyAccount(
        address target,
        bytes32 stateRoot,
        bytes[] memory proof
    ) external pure returns (bytes32 storageHash) {
        (bool exists, bytes memory v) = LibMerkle.verify(
            stateRoot,
            LibMerkle.accountKey(target),
            proof
        );
        if (!exists) return NULL_HASH;
        Memory.Slice[] memory list = RLP.decodeList(v);
        require(list.length >= 2);
        return RLP.readBytes32(list[list.length - 2]);
    }

    function verifyStorage(
        uint256 slot,
        bytes32 storageHash,
        bytes[] memory proof
    ) external pure returns (bytes32) {
        (bool exists, bytes memory v) = LibMerkle.verify(
            storageHash,
            LibMerkle.storageKey(slot),
            proof
        );
        return exists ? RLP.decodeBytes32(v) : bytes32(0);
    }
}
