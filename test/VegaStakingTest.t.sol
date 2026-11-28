// SPDX-License-Identifier: MIT

pragma solidity 0.8.34;

import "forge-std/Test.sol";
import "../src/VegaToken.sol";
import "../src/VegaStaking.sol";

contract VegaStakingTest is Test {
    VegaToken vegaToken;
    VegaStaking vegaStaking;

    // VegaToken parameters
    string name_ = "Vega";
    string symbol_ = "VGA";

    // VegaStaking parameters
    address owner_ = vm.addr(1);
    uint256 stakingPeriod_ = 100000000000000;
    uint256 fixedStakingAmount_ = 10;
    uint256 rewardPerPeriod_ = 1 ether;

    address randomUser = vm.addr(2);

    function setUp() external {
        vegaToken = new VegaToken(name_, symbol_);
        vegaStaking = new VegaStaking(address(vegaToken), owner_, stakingPeriod_, fixedStakingAmount_, rewardPerPeriod_);
    }

    // Deployment and permissions

    function testVegaTokenCorrectlyDeployed() external view {
        assert(address(vegaToken) != address(0));
    }

    function testVegaStakingCorrectlyDeployed() external view {
        assert(address(vegaStaking) != address(0));
    }

    function testShouldRevertIfNotOwner() external {
        uint256 newStakingPeriod_ = 1;

        vm.expectRevert();
        vegaStaking.changeStakingPeriod(newStakingPeriod_);
    }

    function testShouldChangeStakingPeriod() external {
        vm.startPrank(owner_);
        uint256 newStakingPeriod_ = 1;

        uint256 stakingPeriodBefore = vegaStaking.stakingPeriod();
        vegaStaking.changeStakingPeriod(newStakingPeriod_);
        uint256 stakingPeriodAfter = vegaStaking.stakingPeriod();

        assert(stakingPeriodBefore != newStakingPeriod_);
        assert(stakingPeriodAfter == newStakingPeriod_);

        vm.stopPrank();
    }

    function testContractReceivesEtherCorrectly() external {
        vm.startPrank(owner_);
        vm.deal(owner_, 1 ether);

        uint256 etherValue = 1 ether;
        uint256 balanceBefore = address(vegaStaking).balance;
        (bool success,) = address(vegaStaking).call{value: etherValue}("");
        uint256 balanceAfter = address(vegaStaking).balance;

        assert(success);
        assert(balanceAfter - balanceBefore == etherValue);

        vm.stopPrank();
    }

    // depositTokens

    function testIncorrectAmountShouldRevert() external {
        vm.startPrank(randomUser);

        uint256 depositAmount = 1;
        vm.expectRevert("Incorrect Amount");
        vegaStaking.depositTokens(depositAmount);

        vm.stopPrank();
    }

    function testDepositTokensCorrectly() external {
        vm.startPrank(randomUser);

        uint256 tokenAmount = vegaStaking.fixedStakingAmount();
        vegaToken.mint(tokenAmount);

        uint256 userBalanceBefore = vegaStaking.userBalance(randomUser);
        uint256 elapsedPeriodBefore = vegaStaking.elapsedPeriod(randomUser);
        vegaToken.approve(address(vegaStaking), tokenAmount);
        vegaStaking.depositTokens(tokenAmount);
        uint256 userBalanceAfter = vegaStaking.userBalance(randomUser);
        uint256 elapsedPeriodAfter = vegaStaking.elapsedPeriod(randomUser);

        assert(userBalanceAfter - userBalanceBefore == tokenAmount);
        assert(elapsedPeriodBefore == 0);
        assert(elapsedPeriodAfter == block.timestamp);
        vm.stopPrank();
    }

    function testUserCanNotDepositMoreThanOnce() external {
        vm.startPrank(randomUser);

        uint256 tokenAmount = vegaStaking.fixedStakingAmount();
        vegaToken.mint(tokenAmount);

        uint256 userBalanceBefore = vegaStaking.userBalance(randomUser);
        uint256 elapsedPeriodBefore = vegaStaking.elapsedPeriod(randomUser);
        vegaToken.approve(address(vegaStaking), tokenAmount);
        vegaStaking.depositTokens(tokenAmount);
        uint256 userBalanceAfter = vegaStaking.userBalance(randomUser);
        uint256 elapsedPeriodAfter = vegaStaking.elapsedPeriod(randomUser);

        assert(userBalanceAfter - userBalanceBefore == tokenAmount);
        assert(elapsedPeriodBefore == 0);
        assert(elapsedPeriodAfter == block.timestamp);

        vegaToken.mint(tokenAmount);
        vegaToken.approve(address(vegaStaking), tokenAmount);
        vm.expectRevert("User already deposited");
        vegaStaking.depositTokens(tokenAmount);

        vm.stopPrank();
    }

    // withdrawTokens

    function testCanOnlyWithdraw0WithoutDeposit() external {
        vm.startPrank(randomUser);

        uint256 userBalanceBefore = vegaStaking.userBalance(randomUser);
        vegaStaking.withdrawTokens();
        uint256 userBalanceAfter = vegaStaking.userBalance(randomUser);

        assert(userBalanceBefore == 0);
        assert(userBalanceAfter == 0);

        vm.stopPrank();
    }

    function testWithdrawTokensCorrectly() external {
        vm.startPrank(randomUser);

        uint256 tokenAmount = vegaStaking.fixedStakingAmount();
        vegaToken.mint(tokenAmount);

        uint256 userBalanceBefore = vegaStaking.userBalance(randomUser);
        uint256 elapsedPeriodBefore = vegaStaking.elapsedPeriod(randomUser);
        vegaToken.approve(address(vegaStaking), tokenAmount);
        vegaStaking.depositTokens(tokenAmount);
        uint256 userBalanceAfter = vegaStaking.userBalance(randomUser);
        uint256 elapsedPeriodAfter = vegaStaking.elapsedPeriod(randomUser);

        assert(userBalanceAfter - userBalanceBefore == tokenAmount);
        assert(elapsedPeriodBefore == 0);
        assert(elapsedPeriodAfter == block.timestamp);

        uint256 tokenBalanceBefore = vegaToken.balanceOf(randomUser);
        uint256 userBalanceInMapping = vegaStaking.userBalance(randomUser);
        vegaStaking.withdrawTokens();
        uint256 tokenBalanceAfter = vegaToken.balanceOf(randomUser);

        assert(tokenBalanceAfter == tokenBalanceBefore + userBalanceInMapping);

        vm.stopPrank();
    }

    // claimRewards

    function testCanNotClaimIfNotStaking() external {
        vm.startPrank(randomUser);

        vm.expectRevert("Not staking");
        vegaStaking.claimRewards();

        vm.stopPrank();
    }

    function testCanNotClaimIfNotElapsedTime() external {
        vm.startPrank(randomUser);

        uint256 tokenAmount = vegaStaking.fixedStakingAmount();
        vegaToken.mint(tokenAmount);

        uint256 userBalanceBefore = vegaStaking.userBalance(randomUser);
        uint256 elapsedPeriodBefore = vegaStaking.elapsedPeriod(randomUser);
        vegaToken.approve(address(vegaStaking), tokenAmount);
        vegaStaking.depositTokens(tokenAmount);
        uint256 userBalanceAfter = vegaStaking.userBalance(randomUser);
        uint256 elapsedPeriodAfter = vegaStaking.elapsedPeriod(randomUser);

        assert(userBalanceAfter - userBalanceBefore == tokenAmount);
        assert(elapsedPeriodBefore == 0);
        assert(elapsedPeriodAfter == block.timestamp);

        vm.expectRevert("Need to wait");
        vegaStaking.claimRewards();

        vm.stopPrank();
    }

    function testShouldRevertIfNotEther() external {
        vm.startPrank(randomUser);

        uint256 tokenAmount = vegaStaking.fixedStakingAmount();
        vegaToken.mint(tokenAmount);

        uint256 userBalanceBefore = vegaStaking.userBalance(randomUser);
        uint256 elapsedPeriodBefore = vegaStaking.elapsedPeriod(randomUser);
        vegaToken.approve(address(vegaStaking), tokenAmount);
        vegaStaking.depositTokens(tokenAmount);
        uint256 userBalanceAfter = vegaStaking.userBalance(randomUser);
        uint256 elapsedPeriodAfter = vegaStaking.elapsedPeriod(randomUser);

        assert(userBalanceAfter - userBalanceBefore == tokenAmount);
        assert(elapsedPeriodBefore == 0);
        assert(elapsedPeriodAfter == block.timestamp);

        vm.warp(block.timestamp + stakingPeriod_);
        vm.expectRevert("Transfer failed");
        vegaStaking.claimRewards();

        vm.stopPrank();
    }

    function testCanClaimRewardsCorrectly() external {
        vm.startPrank(randomUser);

        uint256 tokenAmount = vegaStaking.fixedStakingAmount();
        vegaToken.mint(tokenAmount);

        uint256 userBalanceBefore = vegaStaking.userBalance(randomUser);
        uint256 elapsedPeriodBefore = vegaStaking.elapsedPeriod(randomUser);
        vegaToken.approve(address(vegaStaking), tokenAmount);
        vegaStaking.depositTokens(tokenAmount);
        uint256 userBalanceAfter = vegaStaking.userBalance(randomUser);
        uint256 elapsedPeriodAfter = vegaStaking.elapsedPeriod(randomUser);

        assert(userBalanceAfter - userBalanceBefore == tokenAmount);
        assert(elapsedPeriodBefore == 0);
        assert(elapsedPeriodAfter == block.timestamp);
        vm.stopPrank();

        vm.startPrank(owner_);
        uint256 etherAmount = 100000 ether;
        vm.deal(owner_, etherAmount);
        (bool success,) = address(vegaStaking).call{value: etherAmount}("");
        require(success, "Test transfer failed");
        vm.stopPrank();

        vm.startPrank(randomUser);
        vm.warp(block.timestamp + stakingPeriod_);
        uint256 etherAmountBefore = randomUser.balance;
        vegaStaking.claimRewards();
        uint256 etherAmountAfter = randomUser.balance;
        uint256 elapsedPeriod = vegaStaking.elapsedPeriod(randomUser);

        assert(etherAmountAfter - etherAmountBefore == rewardPerPeriod_);
        assert(elapsedPeriod == block.timestamp);

        vm.stopPrank();
    }
}
