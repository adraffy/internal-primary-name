// SPDX-License-Identifier: MIT
pragma solidity >=0.8.13;

import {RLP, Memory} from "@oz/utils/RLP.sol";

import {LibMerkle} from "./LibMerkle.sol";

library LibStorage {
    function get(
        address target,
        uint256 slot,
        bytes calldata rlpEncodedBlock,
        bytes[] calldata accountProof,
        bytes[] calldata storageProof
    ) internal view returns (bytes32) {
        Memory.Slice[] memory list = RLP.decodeList(rlpEncodedBlock);
        bytes32 root = RLP.readBytes32(list[3]);
        (bool exists, bytes memory v) = LibMerkle.verify(
            root,
            LibMerkle.accountKey(target),
            accountProof
        );
        if (!exists) return 0;
        list = RLP.decodeList(v);
        require(list.length >= 2);
        root = RLP.readBytes32(list[list.length - 2]);
        (exists, v) = LibMerkle.verify(
            root,
            LibMerkle.storageKey(slot),
            storageProof
        );
        return exists ? RLP.decodeBytes32(v) : bytes32(0);
    }
}
