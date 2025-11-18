// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {DAOContract} from "../src/DAOContract.sol";
import {IERC20} from "../lib/openzeppelin-contracts/contracts/token/ERC20/IERC20.sol";


contract MockToken is IERC20 {
    mapping(address => uint256) public balances;

    function setBalance(address user, uint256 amount) external {
        balances[user] = amount;
    }

    function balanceOf(address account) external view override returns (uint256) {
        return balances[account];
    }

    // Не используются в DAO, но должны существовать
    function totalSupply() external pure override returns (uint256) { return 0; }
    function transfer(address, uint256) external pure override returns (bool) { return false; }
    function allowance(address, address) external pure override returns (uint256) { return 0; }
    function approve(address, uint256) external pure override returns (bool) { return false; }
    function transferFrom(address, address, uint256) external pure override returns (bool) { return false; }
}


contract DAOTest is Test {
    DAOContract dao;
    MockToken token;

    address owner = address(0x1);
    address user1 = address(0x2);
    address user2 = address(0x3);

    uint quorum = 100 * 1e18;
    uint duration = 3 days;

    function setUp() public {
        token = new MockToken();

        vm.startPrank(owner);
        dao = new DAOContract(address(token), quorum, duration);
        vm.stopPrank();

        token.setBalance(user1, 150 * 1e18);
        token.setBalance(user2, 50 * 1e18);
    }

    function testCreateProposal() public {
        vm.startPrank(owner);

        vm.expectEmit(true, true, true, true);
        emit DAOContract.ProposalCreated(0, owner, "Test proposal", block.timestamp + duration);

        dao.createProposal("Test proposal");

        DAOContract.Proposal memory p = dao.getProposal(0);

        assertEq(p.id, 0);
        assertEq(p.description, "Test proposal");
        assertEq(p.executed, false);
        assertEq(p.votes, 0);
        assertEq(p.deadline, block.timestamp + duration);
        assertEq(dao.proposalCount(), 1);

        vm.stopPrank();
    }

    function testVoteSuccess() public {
        vm.prank(owner);
        dao.createProposal("Test");

        vm.startPrank(user1);
        vm.expectEmit(true, true, true, true);
        emit DAOContract.Voted(0, user1, 150 * 1e18);
        dao.vote(0);
        vm.stopPrank();

        DAOContract.Proposal memory p = dao.getProposal(0);
        assertEq(p.votes, 150 * 1e18);
    }

    function testVoteFailsAfterDeadline() public {
        vm.prank(owner);
        dao.createProposal("Test");

        vm.warp(block.timestamp + duration + 1);

        vm.startPrank(user1);
        vm.expectRevert("Voting ended");
        dao.vote(0);
        vm.stopPrank();
    }

    function testVoteFailsIfAlreadyVoted() public {
        vm.prank(owner);
        dao.createProposal("Test");

        vm.prank(user1);
        dao.vote(0);

        vm.startPrank(user1);
        vm.expectRevert("Already voted");
        dao.vote(0);
        vm.stopPrank();
    }

    function testVoteZeroBalanceFails() public {
        vm.prank(owner);
        dao.createProposal("Test");

        vm.startPrank(owner);
        vm.expectRevert("No tokens to vote");
        dao.vote(0);
        vm.stopPrank();
    }

    function testExecuteBeforeDeadlineFails() public {
        vm.prank(owner);
        dao.createProposal("Test");

        vm.startPrank(owner);
        vm.expectRevert("Voting not finished");
        dao.executeProposal(0);
        vm.stopPrank();
    }

    function testExecuteFailsIfQuorumNotReached() public {
        vm.prank(owner);
        dao.createProposal("Test");

        vm.prank(user2);
        dao.vote(0);

        vm.warp(block.timestamp + duration + 1);

        vm.startPrank(owner);
        vm.expectRevert("Quorum not reached");
        dao.executeProposal(0);
        vm.stopPrank();
    }

    function testExecuteSuccess() public {
        vm.prank(owner);
        dao.createProposal("Test");

        vm.prank(user1);
        dao.vote(0);

        vm.warp(block.timestamp + duration + 1);

        vm.startPrank(owner);
        vm.expectEmit(true, true, true, true);
        emit DAOContract.ProposalExecuted(0, owner);

        dao.executeProposal(0);

        DAOContract.Proposal memory p = dao.getProposal(0);
        assertTrue(p.executed);

        vm.stopPrank();
    }
}