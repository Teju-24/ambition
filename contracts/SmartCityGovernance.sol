// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";

contract SmartCityGovernance is Ownable {
    struct Proposal {
        uint256 id;
        string title;
        string description;
        address proposer;
        uint256 startTime;
        uint256 endTime;
        uint256 yesVotes;
        uint256 noVotes;
        uint256 totalVoters;
        ProposalStatus status;
        string category;
    }

    struct Citizen {
        address citizenAddress;
        string name;
        string city;
        uint256 reputation;
        bool isRegistered;
        uint256 totalVotes;
        uint256[] votedProposals;
    }

    enum ProposalStatus {
        Pending,
        Active,
        Passed,
        Rejected,
        Executed
    }

    mapping(uint256 => Proposal) public proposals;
    mapping(address => Citizen) public citizens;
    mapping(address => mapping(uint256 => bool)) public hasVoted;
    mapping(address => uint256[]) public citizenProposals;
    
    uint256 public proposalCount;
    uint256 public constant VOTING_DURATION = 7 days;
    uint256 public constant MINIMUM_REPUTATION = 50;
    uint256 public constant VOTING_THRESHOLD = 51; // 51% majority

    event CitizenRegistered(address indexed citizen, string name, string city);
    event ProposalCreated(uint256 indexed proposalId, string title, address indexed proposer);
    event VoteCast(uint256 indexed proposalId, address indexed voter, bool vote, uint256 weight);
    event ProposalExecuted(uint256 indexed proposalId, address indexed executor);

    constructor() Ownable(msg.sender) {}

    function registerCitizen(
        string memory name,
        string memory city
    ) external {
        require(!citizens[msg.sender].isRegistered, "Already registered");
        require(bytes(name).length > 0, "Name required");
        require(bytes(city).length > 0, "City required");

        citizens[msg.sender] = Citizen({
            citizenAddress: msg.sender,
            name: name,
            city: city,
            reputation: 100,
            isRegistered: true,
            totalVotes: 0,
            votedProposals: new uint256[](0)
        });

        emit CitizenRegistered(msg.sender, name, city);
    }

    function createProposal(
        string memory title,
        string memory description,
        string memory category
    ) external returns (uint256) {
        require(citizens[msg.sender].isRegistered, "Not a registered citizen");
        require(citizens[msg.sender].reputation >= MINIMUM_REPUTATION, "Insufficient reputation");
        require(bytes(title).length > 0, "Title required");
        require(bytes(description).length > 0, "Description required");

        proposalCount++;
        proposals[proposalCount] = Proposal({
            id: proposalCount,
            title: title,
            description: description,
            proposer: msg.sender,
            startTime: block.timestamp,
            endTime: block.timestamp + VOTING_DURATION,
            yesVotes: 0,
            noVotes: 0,
            totalVoters: 0,
            status: ProposalStatus.Active,
            category: category
        });

        citizenProposals[msg.sender].push(proposalCount);

        emit ProposalCreated(proposalCount, title, msg.sender);
        return proposalCount;
    }

    function vote(uint256 proposalId, bool vote) external {
        Proposal storage proposal = proposals[proposalId];
        require(citizens[msg.sender].isRegistered, "Not a registered citizen");
        require(proposal.status == ProposalStatus.Active, "Proposal not active");
        require(block.timestamp <= proposal.endTime, "Voting period ended");
        require(!hasVoted[msg.sender][proposalId], "Already voted");

        uint256 voteWeight = citizens[msg.sender].reputation;
        
        if (vote) {
            proposal.yesVotes += voteWeight;
        } else {
            proposal.noVotes += voteWeight;
        }

        proposal.totalVoters++;
        citizens[msg.sender].totalVotes++;
        citizens[msg.sender].votedProposals.push(proposalId);
        hasVoted[msg.sender][proposalId] = true;

        emit VoteCast(proposalId, msg.sender, vote, voteWeight);
    }

    function executeProposal(uint256 proposalId) external {
        Proposal storage proposal = proposals[proposalId];
        require(proposal.status == ProposalStatus.Active, "Proposal not active");
        require(block.timestamp > proposal.endTime, "Voting period not ended");

        uint256 totalVotes = proposal.yesVotes + proposal.noVotes;
        require(totalVotes > 0, "No votes cast");

        uint256 yesPercentage = (proposal.yesVotes * 100) / totalVotes;
        
        if (yesPercentage >= VOTING_THRESHOLD) {
            proposal.status = ProposalStatus.Passed;
        } else {
            proposal.status = ProposalStatus.Rejected;
        }

        emit ProposalExecuted(proposalId, msg.sender);
    }

    function updateCitizenReputation(address citizen, uint256 newReputation) external onlyOwner {
        require(citizens[citizen].isRegistered, "Citizen not registered");
        require(newReputation <= 100, "Reputation cannot exceed 100");

        citizens[citizen].reputation = newReputation;
    }

    function getProposal(uint256 proposalId) external view returns (
        uint256 id,
        string memory title,
        string memory description,
        address proposer,
        uint256 startTime,
        uint256 endTime,
        uint256 yesVotes,
        uint256 noVotes,
        uint256 totalVoters,
        ProposalStatus status,
        string memory category
    ) {
        Proposal storage proposal = proposals[proposalId];
        return (
            proposal.id,
            proposal.title,
            proposal.description,
            proposal.proposer,
            proposal.startTime,
            proposal.endTime,
            proposal.yesVotes,
            proposal.noVotes,
            proposal.totalVoters,
            proposal.status,
            proposal.category
        );
    }

    function getCitizen(address citizenAddress) external view returns (
        address citizen,
        string memory name,
        string memory city,
        uint256 reputation,
        bool isRegistered,
        uint256 totalVotes
    ) {
        Citizen storage c = citizens[citizenAddress];
        return (
            c.citizenAddress,
            c.name,
            c.city,
            c.reputation,
            c.isRegistered,
            c.totalVotes
        );
    }

    function getCitizenProposals(address citizen) external view returns (uint256[] memory) {
        return citizenProposals[citizen];
    }

    function getCitizenVotedProposals(address citizen) external view returns (uint256[] memory) {
        return citizens[citizen].votedProposals;
    }

    function getTotalProposals() external view returns (uint256) {
        return proposalCount;
    }

    function hasCitizenVoted(address citizen, uint256 proposalId) external view returns (bool) {
        return hasVoted[citizen][proposalId];
    }
}
