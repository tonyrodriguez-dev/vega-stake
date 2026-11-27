// SPDX-License-Identifier: MIT

pragma solidity 0.8.34;

import "forge-std/Test.sol";
import "../src/VegaToken.sol";

contract VegaTokenTest is Test {
    VegaToken vegaToken;

    string name_ = "Vega";
    string symbol_ = "VGA";
    address randomUser = vm.addr(2);

    function setUp() external {
        vegaToken = new VegaToken(name_, symbol_);
    }

    function testVegaTokenMintsCorrectly() external {
        vm.startPrank(randomUser);
        uint256 amount_ = 1 ether;

        uint256 balanceBefore_ = vegaToken.balanceOf(randomUser);
        vegaToken.mint(amount_);
        uint256 balanceAfter_ = vegaToken.balanceOf(randomUser);

        assert(balanceAfter_ - balanceBefore_ == amount_);

        vm.stopPrank();
    }
}
