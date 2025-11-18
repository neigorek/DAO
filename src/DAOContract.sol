// SPDX-License-Identifier: MIT
pragma solidity ^0.8.3;
import {Ownable} from "../lib/openzeppelin-contracts/contracts/access/Ownable.sol";
import {IERC20} from "../lib/openzeppelin-contracts/contracts/token/ERC20/IERC20.sol";

contract DAOContract is Ownable {
    

    IERC20 public voteToken;
    uint public quorum;
    uint public duration;

    constructor(address _voteToken, uint _quorum, uint _duration) Ownable(msg.sender) {
        require(_voteToken != address(0), "Invalid token");
        require(_quorum > 0, "Quorum must be > 0");
        require(_duration > 0, "Duration must be > 0");

        voteToken = IERC20(_voteToken);
        quorum = _quorum;
        duration = _duration;
    }

    struct Proposal {
        uint id;
        string description;
        bool executed;
        uint votes;
        uint deadline;
    }

    uint public proposalCount;
    mapping(uint => Proposal) public proposals;

    mapping(uint => mapping(address => bool)) public hasVoted;

    // Events
    event ProposalCreated(uint id, address creator, string description, uint deadline);
    event ProposalExecuted(uint id, address executor);
    event Voted(uint id, address voter, uint weight);

    function createProposal(string memory _description) external onlyOwner {
        require(bytes(_description).length > 0, "Description cannot be empty");

        uint id = proposalCount;

        proposals[id] = Proposal({
            id: id,
            description: _description,
            executed: false,
            votes: 0,
            deadline: block.timestamp + duration
        });

        emit ProposalCreated(id, msg.sender, _description, block.timestamp + duration);

        proposalCount++;
    }

    function vote(uint _id) external {
        require(_id < proposalCount, "Proposal does not exist");
        Proposal storage p = proposals[_id];

        require(block.timestamp <= p.deadline, "Voting ended");
        require(!p.executed, "Already executed");
        require(!hasVoted[_id][msg.sender], "Already voted");

        uint weight = voteToken.balanceOf(msg.sender);
        require(weight > 0, "No tokens to vote");

        hasVoted[_id][msg.sender] = true;
        p.votes += weight;

        emit Voted(_id, msg.sender, weight);
    }

    function executeProposal(uint _id) external onlyOwner {
        require(_id < proposalCount, "Proposal does not exist");
        Proposal storage p = proposals[_id];

        require(!p.executed, "Already executed");
        require(block.timestamp > p.deadline, "Voting not finished");
        require(p.votes >= quorum, "Quorum not reached");

        p.executed = true;

        emit ProposalExecuted(_id, msg.sender);
    }

    function getProposal(uint _id) external view returns (Proposal memory) {
        require(_id < proposalCount, "Proposal does not exist");
        return proposals[_id];
    }
}