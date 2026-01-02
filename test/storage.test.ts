import { describe, afterAll, it } from "bun:test";
import { Foundry } from "@adraffy/blocksmith";
import { ethers } from "ethers";

describe("storage", async () => {
	const F = await Foundry.launch();
	afterAll(F.shutdown);

	it("verify", async () => {
		const SLOT = 123n;
		const NAME = "chonk";

		const C = await F.deploy(`contract C {
			constructor() {
				assembly {
					sstore(${SLOT}, ${ethers.id(NAME)})
				}
			}
		}`);

		const V = await F.deploy(`
			import "@src/LibStorage.sol";
			contract V {
				function verify(string calldata name, bytes calldata rlpBlock, bytes[] calldata accountProof, bytes[] calldata storageProof) external view {
					require(keccak256(bytes(name)) == LibStorage.get(${C.target}, ${SLOT}, rlpBlock, accountProof, storageProof));
				}
			}
		`);

		const block = await F.provider.send("eth_getBlockByNumber", [
			"latest",
			false,
		]);
		const rlpBlock = ethers.encodeRlp([
			block.parentHash,
			block.sha3Uncles,
			block.miner,
			block.stateRoot,
			block.transactionsRoot,
			block.receiptsRoot,
			block.logsBloom,
			ethers.toBeHex(block.difficulty),
			ethers.toBeHex(block.number),
			ethers.toBeHex(block.gasLimit),
			ethers.toBeHex(block.gasUsed),
			ethers.toBeHex(block.timestamp),
			block.extraData,
			block.mixHash,
			block.nonce,
			// optional
			ethers.toBeHex(block.baseFeePerGas),
			block.withdrawalsRoot,
			ethers.toBeHex(block.blobGasUsed),
			ethers.toBeHex(block.excessBlobGas),
			block.parentBeaconBlockRoot,
			block.requestsHash,
		]);

		const proof = await F.provider.send("eth_getProof", [
			C.target,
			[ethers.toBeHex(SLOT, 32)],
			block.number,
		]);

		await F.nextBlock();
		await V.verify(
			NAME,
			rlpBlock,
			proof.accountProof,
			proof.storageProof[0].proof
		);
	});
});
