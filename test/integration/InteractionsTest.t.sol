// SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

// Integration tests help verify script-contract interaction

import {Test, console} from "forge-std/Test.sol";
import {Raffle} from "../../src/Raffle.sol";
import {DeployRaffle} from "../../script/DeployRaffle.s.sol";
import {HelperConfig} from "../../script/HelperConfig.s.sol";
import {VRFCoordinatorV2_5Mock} from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";
import {Vm} from "forge-std/Vm.sol";


contract InteractionsTest is Test {
  Raffle public raffle;
  HelperConfig public helperConfig;

  uint256 entranceFee;
  uint256 interval;
  address vrfCoordinator;
  bytes32 gasLane;
  uint32 callbackGasLimit;
  uint256 subscriptionId;

  address USER = makeAddr("user");
  uint256 constant STARTING_BALANCE = 10 ether;

  function setUp() public {
    DeployRaffle deployRaffle = new DeployRaffle();
    (raffle, helperConfig) = deployRaffle.deployContract();
    HelperConfig.NetworkConfig memory config = helperConfig.getConfig();
    entranceFee = config.entranceFee;
    interval = config.interval;
    vrfCoordinator = config.vrfCoordinator;
    gasLane = config.gasLane;
    callbackGasLimit = config.callbackGasLimit;
    subscriptionId = config.subscriptionId;

    // set test player and balance
    vm.deal(USER, STARTING_BALANCE);
  }

  function testFullInteractionFlow() public {
    vm.prank(USER);
    raffle.enterRaffle{value: entranceFee}();

    // simulate time pass or upkeep
    vm.warp(block.timestamp + interval + 1);
    vm.roll(block.number + 1);

    // perfrom upkeep
    vm.recordLogs();
    raffle.performUpkeep("");

    Vm.Log[] memory entries = vm.getRecordedLogs();
    bytes32 requestId = entries[1].topics[1];

    // fulfill random words
    VRFCoordinatorV2_5Mock(vrfCoordinator).fulfillRandomWords(uint256(requestId), address(raffle));

    // verify winner
    assertEq(raffle.getRecentWinner(), USER, "Winner should be PLAYER");
    assertEq(USER.balance, STARTING_BALANCE, "Payout incorrect");
    assertEq(uint256(raffle.getRaffleState()), 0, "Raffle should reset OPEN");
  }

}