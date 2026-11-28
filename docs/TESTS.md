# Tests explained

Every test below passes (`forge test`: 23 passed, 0 failed) and `forge coverage` reports 100 % lines, statements, branches and functions in `src/`. For each test: what it checks and which mutation it kills. "Mutation" means breaking `VegaStaking.sol` on purpose and checking that at least one test fails (see the table at the end).

Shared setup (`setUp`): deploy `VegaToken("Vega", "VGA")`, then `VegaStaking` with `fixedStakingAmount = 10`, `stakingPeriod = 100000000000000`, `rewardPerPeriod = 1 ether`, `owner = vm.addr(1)`. The staker is `randomUser = vm.addr(2)`.

## `test/VegaTokenTest.t.sol`

### 1. `testVegaTokenMintsCorrectly`
`randomUser` mints 1 ether of VGA and the balance grows by exactly that amount. Covers `VegaToken.mint`. Kills no `VegaStaking` mutation (it tests the token).

## `test/VegaStakingTest.t.sol` (base suite)

### 2. `testVegaTokenCorrectlyDeployed` / 3. `testVegaStakingCorrectlyDeployed`
Each contract has a non-zero address. They only prove deployment worked; test 19 checks the stored values.

### 4. `testShouldRevertIfNotOwner`
Calls `changeStakingPeriod` from the test contract (not the owner) and expects a revert. Kills mutation 6 (remove `onlyOwner` from `changeStakingPeriod`). `expectRevert()` without data accepts any revert; test 20 is the strict version.

### 5. `testShouldChangeStakingPeriod`
As owner, changes the period to 1: the value was different before and is 1 after.

### 6. `testContractReceivesEtherCorrectly`
The owner sends 1 ether: `success` is true and the contract balance grows by exactly 1 ether. Happy path only; test 16 covers a non-owner.

### 7. `testIncorrectAmountShouldRevert`
Depositing 1 (fixed amount is 10) reverts with `"Incorrect Amount"`. Kills mutation 1. The exact message matters: without the `require` the call would still revert, but with `ERC20InsufficientAllowance`.

### 8. `testDepositTokensCorrectly`
Mint, approve, deposit: `userBalance` grows by 10 and `elapsedPeriod` goes from 0 to `block.timestamp`.

### 9. `testUserCanNotDepositMoreThanOnce`
After a valid deposit, a second one (with a new mint and approve, so allowance is not the reason) reverts with `"User already deposited"`. Kills mutation 2.

### 10. `testCanOnlyWithdraw0WithoutDeposit`
Withdrawing without a deposit does not revert and `userBalance` stays at 0.

### 11. `testWithdrawTokensCorrectly`
Deposit, then withdraw: the user's token balance equals the previous balance plus the deposit.

### 12. `testCanNotClaimIfNotStaking`
Claiming without a deposit reverts with `"Not staking"`. Kills mutation 3.

### 13. `testCanNotClaimIfNotElapsedTime`
Deposit and claim in the same block reverts with `"Need to wait"`. Kills mutation 4.

### 14. `testShouldRevertIfNotEther`
Deposit, warp one full period, claim with an unfunded contract: reverts with `"Transfer failed"`. Kills mutation 5 (and 12, because with `>` the claim fails earlier with `"Need to wait"`).

### 15. `testCanClaimRewardsCorrectly`
The user deposits, the owner funds the contract, warp exactly one period, claim: the user's ETH grows by exactly `rewardPerPeriod` and `elapsedPeriod == block.timestamp`. Kills mutations 10, 11 and 12.

## `test/VegaStakingGapsTest.t.sol`

### Gaps found by the mutation check

### 16. `testNonOwnerCanNotFundApp`
A user with ETH sends it to the contract: `success` is false and the contract balance stays at 0. Kills mutation 7 (remove `onlyOwner` from `receive`), which survived the base suite.

### 17. `testWithdrawClearsUserBalance`
Deposit and withdraw: `userBalance` is 0 and the contract holds 0 tokens. Kills mutation 8 (do not zero `userBalance`), which survived the base suite.

### 18. `testChangeStakingPeriodEmitsEvent`
`vm.expectEmit` on `ChangeStakingPeriod(1)`. Kills mutation 9 (do not emit), which survived the base suite.

### Hardening (stronger versions of the base tests)

### 19. `testConstructorSetsValues`
`stakingToken`, `owner`, `stakingPeriod`, `fixedStakingAmount` and `rewardPerPeriod` match the `setUp` values.

### 20. `testNonOwnerRevertsWithOwnableError`
As `randomUser`, `changeStakingPeriod` reverts with exactly `OwnableUnauthorizedAccount(randomUser)`. Kills mutation 6.

### 21. `testDepositMovesTokens`
After depositing, the user has 10 tokens less and the contract 10 more.

### 22. `testClaimReducesAppEtherAndKeepsDeposit`
After a claim, the contract's ETH drops by exactly `rewardPerPeriod` and `userBalance` is still 10. Kills mutations 10 and 12.

### 23. `testSecondImmediateClaimReverts`
A valid claim followed by an immediate second claim reverts with `"Need to wait"`. Kills mutations 4, 11 and 12.

## Mutation results

Each mutation was applied alone to `src/VegaStaking.sol`, `forge test` was run, and the file was restored with `git checkout`.

| # | Mutation | Result | Failing tests |
|---|---|---|---|
| 1 | Remove `require` "Incorrect Amount" | Killed | `testIncorrectAmountShouldRevert` |
| 2 | Remove `require` "User already deposited" | Killed | `testUserCanNotDepositMoreThanOnce` |
| 3 | Remove `require` "Not staking" | Killed | `testCanNotClaimIfNotStaking` |
| 4 | Remove `require` "Need to wait" | Killed | `testCanNotClaimIfNotElapsedTime`, `testSecondImmediateClaimReverts` |
| 5 | Remove `require(success)` | Killed | `testShouldRevertIfNotEther` |
| 6 | Remove `onlyOwner` from `changeStakingPeriod` | Killed | `testNonOwnerRevertsWithOwnableError`, `testShouldRevertIfNotOwner` |
| 7 | Remove `onlyOwner` from `receive` | Killed | `testNonOwnerCanNotFundApp` |
| 8 | Do not zero `userBalance` in withdraw | Killed | `testWithdrawClearsUserBalance` |
| 9 | Do not emit `ChangeStakingPeriod` | Killed | `testChangeStakingPeriodEmitsEvent` |
| 10 | Pay `rewardPerPeriod * 2` | Killed | `testCanClaimRewardsCorrectly`, `testClaimReducesAppEtherAndKeepsDeposit` |
| 11 | Do not reset `elapsedPeriod` in claim | Killed | `testCanClaimRewardsCorrectly`, `testSecondImmediateClaimReverts` |
| 12 | Change `>=` to `>` in "Need to wait" | Killed | `testCanClaimRewardsCorrectly`, `testClaimReducesAppEtherAndKeepsDeposit`, `testSecondImmediateClaimReverts`, `testShouldRevertIfNotEther` |

**12 / 12 killed.**
