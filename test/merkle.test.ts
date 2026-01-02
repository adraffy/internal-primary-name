import { describe, afterAll } from "bun:test";
import { Foundry } from "@adraffy/blocksmith";
import { ethers } from "ethers";

describe("merkle", async () => {
	const F = await Foundry.launch();
	afterAll(F.shutdown);

	const SLOT = 123n;
	const VALUE = 456n;
	
	const T = await F.deploy({ file: "MerkleTester" });
	const C = await F.deploy(`contract C {
		constructor() {
			assembly { sstore(${SLOT}, ${VALUE}) }
		}
	}`);

	const block = await F.provider.send("eth_getBlockByNumber", [
		"latest",
		false,
	]);

	const proof = await F.provider.send("eth_getProof", [
		C.target,
		[ethers.toBeHex(SLOT, 32)],
		block.number,
	]);

	console.log(
		await T.verifyAccount.estimateGas(
			C.target,
			block.stateRoot,
			proof.accountProof
		)
	);
	const storageHash = await T.verifyAccount(
		C.target,
		block.stateRoot,
		proof.accountProof
	);
	console.log(storageHash === proof.storageHash);

	console.log(
		await T.verifyStorage.estimateGas(
			SLOT,
			proof.storageHash,
			proof.storageProof[0].proof
		)
	);
	const value = BigInt(
		await T.verifyStorage(SLOT, proof.storageHash, proof.storageProof[0].proof)
	);
	console.log(VALUE === value);
});
