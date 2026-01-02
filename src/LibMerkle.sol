// SPDX-License-Identifier: MIT
pragma solidity >=0.8.13;

import {RLP, Memory} from "@oz/utils/RLP.sol";

bytes32 constant NULL_HASH = keccak256(hex"80");

library LibMerkle {
    function accountKey(address target) internal pure returns (bytes memory) {
        return toNibblePath(abi.encode(keccak256(abi.encodePacked(target))));
    }

    function storageKey(uint256 slot) internal pure returns (bytes memory) {
        return toNibblePath(abi.encode(keccak256(abi.encode(slot))));
    }

    function toNibblePath(
        bytes memory v
    ) internal pure returns (bytes memory nibbles) {
        unchecked {
            uint256 n = v.length << 1;
            nibbles = new bytes(n);
            for (uint256 i; i < n; ) {
                uint8 b = uint8(v[i >> 1]);
                nibbles[i++] = bytes1(b >> 4);
                nibbles[i++] = bytes1(b & 15);
            }
        }
    }

    function decodePath(
        bytes memory v
    ) internal pure returns (bytes memory nibbles, bool isLeaf) {
        unchecked {
            uint8 first = uint8(v[0]);
            bool isOdd = (first & 16) != 0;
            isLeaf = (first & 32) != 0;
            nibbles = new bytes((v.length << 1) - (isOdd ? 1 : 2));
            uint256 i;
            if (isOdd) {
                nibbles[i++] = bytes1(first & 15);
            }
            for (uint256 j = 1; j < v.length; ++j) {
                uint8 b = uint8(v[j]);
                nibbles[i++] = bytes1(b >> 4);
                nibbles[i++] = bytes1(b & 15);
            }
        }
    }

    function verify(
        bytes32 root,
        bytes memory keyNibbles,
        bytes[] memory rlpNodes
    ) internal pure returns (bool exists, bytes memory value) {
        unchecked {
            uint256 k;
            for (uint256 i; i < rlpNodes.length; ++i) {
                bytes memory rlp = rlpNodes[i];
                require(keccak256(rlp) == root);
                Memory.Slice[] memory list = RLP.decodeList(rlp);
                Memory.Slice next;
                if (list.length == 17) {
                    require(k < keyNibbles.length);
                    next = list[uint8(keyNibbles[k])];
                    ++k;
                } else {
                    require(list.length == 2);
                    (bytes memory nibbles, bool isLeaf) = decodePath(
                        RLP.readBytes(list[0])
                    );
                    uint256 remaining = keyNibbles.length - k;
                    require(remaining >= nibbles.length);
                    uint256 common;
                    while (
                        k < keyNibbles.length &&
                        common < nibbles.length &&
                        keyNibbles[k] == nibbles[common]
                    ) {
                        ++k;
                        ++common;
                    }
                    next = list[1];
                    if (isLeaf) {
                        require(remaining == common);
                        if (common == nibbles.length) {
                            return (true, RLP.readBytes(next));
                        } else {
                            return (false, "");
                        }
                    } else if (common != nibbles.length) {
                        return (false, "");
                    }
                }
                rlp = RLP.readBytes(next);
                if (rlp.length == 32) {
                    // forge-lint: disable-next-line(unsafe-typecast)
                    root = bytes32(rlp);
                } else {
                    require(rlp.length < 32);
                    //root = keccak256(RLP.encode(rlp));
                    assembly {
                        root := keccak256(
                            shr(128, next),
                            and(next, 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF) // type(uint128).max
                        )
                    }
                }
            }
            require(root == NULL_HASH);
        }
    }
}
