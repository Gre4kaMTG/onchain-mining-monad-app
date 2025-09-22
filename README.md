# Bitcoin-Style Mineable Token (Demo)

This  smart contract is designed for the Monad testnet app  and emulates Bitcoin-style mining. It provides a limited token supply, block rewards, and halving logic. The contract implements a minimal ERC-20-like token model with balances and transfers.

## Key Features

- Bitcoin-style mining: Users can call `mine(nonce)` to attempt mining. The contract checks a hash based on the nonce, miner's address, and previous block hash against a difficulty target.
- Block rewards and halving: Successful miners receive a reward. Rewards start at a fixed amount and halve every set number of successful mining epochs (`halvingInterval`) until `maxSupply` is reached.
- ERC-20-like functionality: Basic balance tracking and `transfer` function for moving tokens.
- Replay protection: Prevents reuse of the same mining solution.
- Owner controls: The owner can adjust the difficulty target (`target`), the halving interval, and rescue mistakenly sent ERC-20 tokens.

## Parameters

- maxSupply — total token cap in smallest units. Example: `21_000_000 * 10**18` for a Bitcoin-like cap with 18 decimals.
- initialReward — reward for the first successful solution. Example: `50 * 10**18`.
- halvingInterval — number of successful mines before rewards halve. In Bitcoin, ~210,000 blocks; here it counts successful `mine()` calls.
- initialTarget — starting difficulty target. Lower values make mining harder. For testnets, higher values are recommended for easier mining.

## Usage

1. Deploy the contract with desired parameters: `maxSupply`, `initialReward`, `halvingInterval`, `initialTarget`.
2. Call `mine(nonce)` to attempt mining a token. If successful, the miner receives the current reward.
3. Transfer tokens using `transfer(to, amount)` like a standard ERC-20 token.
4. The owner can adjust difficulty with `setTarget(newTarget)` or halving interval with `setHalvingInterval(newInterval)`.
5. Rescue accidentally sent ERC-20 tokens using `rescueERC20(tokenAddress, to, amount)`.

