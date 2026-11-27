// SPDX-License-Identifier: MIT

pragma solidity 0.8.34;

import "forge-std/Test.sol";
import "../src/VegaToken.sol";
import "../src/VegaStaking.sol";

// Extra tests that close the 3 gaps found by the mutation check (16-18)
// and the stronger versions of the course tests (19-23).
contract VegaStakingGapsTest is Test {
    VegaToken vegaToken;
    VegaStaking vegaStaking;

    address owner_ = vm.addr(1);
    address randomUser = vm.addr(2);
    uint256 stakingPeriod_ = 100000000000000;
    uint256 fixedStakingAmount_ = 10;
    uint256 rewardPerPeriod_ = 1 ether;

    event ChangeStakingPeriod(uint256 newStakingPeriod_);

    function setUp() external {
        vegaToken = new VegaToken("Vega", "VGA");
        vegaStaking = new VegaStaking(address(vegaToken), owner_, stakingPeriod_, fixedStakingAmount_, rewardPerPeriod_);
    }

    // Gap 1: only the owner can fund the app (kills "remove onlyOwner from receive")
    function testNonOwnerCanNotFundApp() external {
        vm.deal(randomUser, 1 ether);

        vm.startPrank(randomUser);
        (bool success,) = address(vegaStaking).call{value: 1 ether}("");
        vm.stopPrank();

        assertFalse(success);
        assertEq(address(vegaStaking).balance, 0);
    }

    // Gap 2: withdraw clears the internal record (kills "do not zero userBalance")
    function testWithdrawClearsUserBalance() external {
        vm.startPrank(randomUser);
        vegaToken.mint(fixedStakingAmount_);
        vegaToken.approve(address(vegaStaking), fixedStakingAmount_);
        vegaStaking.depositTokens(fixedStakingAmount_);
        vegaStaking.withdrawTokens();
        vm.stopPrank();

        assertEq(vegaStaking.userBalance(randomUser), 0);
        assertEq(vegaToken.balanceOf(address(vegaStaking)), 0);
    }

    // Gap 3: the period change is announced (kills "do not emit ChangeStakingPeriod")
    function testChangeStakingPeriodEmitsEvent() external {
        vm.startPrank(owner_);
        vm.expectEmit(address(vegaStaking));
        emit ChangeStakingPeriod(1);
        vegaStaking.changeStakingPeriod(1);
        vm.stopPrank();
    }

    // Hardening 1: the constructor stores every value
    function testConstructorSetsValues() external view {
        assertEq(vegaStaking.stakingToken(), address(vegaToken));
        assertEq(vegaStaking.owner(), owner_);
        assertEq(vegaStaking.stakingPeriod(), stakingPeriod_);
        assertEq(vegaStaking.fixedStakingAmount(), fixedStakingAmount_);
        assertEq(vegaStaking.rewardPerPeriod(), rewardPerPeriod_);
    }

    // Hardening 2: a random user is rejected with the exact Ownable error
    function testNonOwnerRevertsWithOwnableError() external {
        vm.startPrank(randomUser);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, randomUser));
        vegaStaking.changeStakingPeriod(1);
        vm.stopPrank();
    }

    // Hardening 3: the deposit really moves the tokens
    function testDepositMovesTokens() external {
        vm.startPrank(randomUser);
        vegaToken.mint(fixedStakingAmount_);
        vegaToken.approve(address(vegaStaking), fixedStakingAmount_);

        uint256 userTokensBefore = vegaToken.balanceOf(randomUser);
        uint256 appTokensBefore = vegaToken.balanceOf(address(vegaStaking));
        vegaStaking.depositTokens(fixedStakingAmount_);
        vm.stopPrank();

        assertEq(vegaToken.balanceOf(randomUser), userTokensBefore - fixedStakingAmount_);
        assertEq(vegaToken.balanceOf(address(vegaStaking)), appTokensBefore + fixedStakingAmount_);
    }

    // Hardening 4: the claim pays from the app and keeps the deposit
    function testClaimReducesAppEtherAndKeepsDeposit() external {
        vm.startPrank(randomUser);
        vegaToken.mint(fixedStakingAmount_);
        vegaToken.approve(address(vegaStaking), fixedStakingAmount_);
        vegaStaking.depositTokens(fixedStakingAmount_);
        vm.stopPrank();

        vm.deal(owner_, 10 ether);
        vm.startPrank(owner_);
        (bool success,) = address(vegaStaking).call{value: 10 ether}("");
        require(success, "Test transfer failed");
        vm.stopPrank();

        vm.warp(block.timestamp + stakingPeriod_);
        uint256 appEtherBefore = address(vegaStaking).balance;
        vm.startPrank(randomUser);
        vegaStaking.claimRewards();
        vm.stopPrank();

        assertEq(address(vegaStaking).balance, appEtherBefore - rewardPerPeriod_);
        assertEq(vegaStaking.userBalance(randomUser), fixedStakingAmount_);
    }

    // Hardening 5: after a claim the timer restarts
    function testSecondImmediateClaimReverts() external {
        vm.startPrank(randomUser);
        vegaToken.mint(fixedStakingAmount_);
        vegaToken.approve(address(vegaStaking), fixedStakingAmount_);
        vegaStaking.depositTokens(fixedStakingAmount_);
        vm.stopPrank();

        vm.deal(owner_, 10 ether);
        vm.startPrank(owner_);
        (bool success,) = address(vegaStaking).call{value: 10 ether}("");
        require(success, "Test transfer failed");
        vm.stopPrank();

        vm.warp(block.timestamp + stakingPeriod_);
        vm.startPrank(randomUser);
        vegaStaking.claimRewards();
        vm.expectRevert("Need to wait");
        vegaStaking.claimRewards();
        vm.stopPrank();
    }
}
