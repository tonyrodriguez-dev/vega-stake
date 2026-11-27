# Vega Stake

A staking app built with Foundry. Users lock a fixed amount of the ERC-20 token **VGA** and earn a reward in **native ETH** for every staking period that passes.

## Contracts

- **`src/VegaToken.sol`**: OpenZeppelin `ERC20` token (`Vega` / `VGA`). `mint(amount_)` is open to anyone because it is a test token.
- **`src/VegaStaking.sol`**: `Ownable` staking contract.
  - `fixedStakingAmount`: the only amount a user can deposit, once.
  - `stakingPeriod`: seconds a user must wait between reward claims.
  - `rewardPerPeriod`: ETH paid on each claim.

## How it works

1. **Fund**: the owner sends ETH to the contract (plain transfer, handled by `receive`, owner only). Emits `EtherSent`.
2. **Deposit**: the user calls `approve(stakingAddress, fixedStakingAmount)` on VGA, then `depositTokens(fixedStakingAmount)`. Any other amount reverts with `"Incorrect Amount"`; a second deposit reverts with `"User already deposited"`.
3. **Claim**: once `stakingPeriod` has passed since the deposit (or the last claim), `claimRewards()` sends `rewardPerPeriod` ETH and restarts the timer. Reverts with `"Not staking"`, `"Need to wait"` or `"Transfer failed"` (contract without enough ETH).
4. **Withdraw**: `withdrawTokens()` returns the whole deposit (checks-effects-interactions: the balance is cleared before the transfer).

The owner can change the period with `changeStakingPeriod(newStakingPeriod_)`, which emits `ChangeStakingPeriod`.

## Commands

```bash
forge build
forge test
forge coverage --report summary
```

## Results

- **23 tests** passing (`test/VegaTokenTest.t.sol`, `test/VegaStakingTest.t.sol`, `test/VegaStakingGapsTest.t.sol`).
- **100 %** coverage of lines, statements, branches and functions in `src/`.
- **12 / 12** manual mutations killed.

Each test and the mutation table are explained in [`docs/TESTS.md`](docs/TESTS.md).
