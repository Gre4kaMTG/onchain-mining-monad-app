// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/// @title  Bitcoin-style mining token (educational/demo)
/// @notice Simple on-chain PoW token. NOT production-grade.
contract BitcoinLikeMineableToken {
    string public name = "DemoBTCStyle";
    string public symbol = "dBTC";
    uint8 public decimals = 18;

    // balances and basic ERC20-like transfer
    mapping(address => uint256) public balanceOf;
    uint256 public totalSupply;

    // mining parameters
    uint256 public maxSupply;           // cap
    uint256 public initialReward;      // in token smallest units
    uint256 public halvingInterval;    // number of successful mines per halving
    uint256 public epochCount;         // number of successful mines done so far

    // difficulty target: a uint256 target; lower => harder
    uint256 public target;

    address public owner;

    // prevent reuse of identical solutions
    mapping(bytes32 => bool) public solutionUsed;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Mined(address indexed miner, uint256 reward, bytes32 solutionHash, uint256 epoch);
    event TargetUpdated(uint256 oldTarget, uint256 newTarget);
    event HalvingIntervalUpdated(uint256 oldInterval, uint256 newInterval);

    modifier onlyOwner() {
        require(msg.sender == owner, "owner only");
        _;
    }

    constructor(
        uint256 _maxSupply,
        uint256 _initialReward,
        uint256 _halvingInterval,
        uint256 _initialTarget
    ) {
        owner = msg.sender;
        maxSupply = _maxSupply;
        initialReward = _initialReward;
        halvingInterval = _halvingInterval;
        target = _initialTarget;
        // optionally seed a tiny genesis supply to deployer
        uint256 seed = 0;
        if (seed > 0) {
            balanceOf[msg.sender] = seed;
            totalSupply = seed;
            emit Transfer(address(0), msg.sender, seed);
        }
    }

    /// @notice compute current reward with halving every halvingInterval epochs
    function currentReward() public view returns (uint256) {
        uint256 halvings = epochCount / halvingInterval;
        // shift right (divide by 2^halvings) but floor to zero
        uint256 r = initialReward;
        if (halvings >= 256) return 0;
        r = r >> halvings;
        return r;
    }

    /// @notice miners call this with a nonce. If keccak(nonce, miner, prevBlockHash) <= target, they win.
    /// @dev using blockhash(block.number-1) makes result depend on previous block; still manipulable by validators.
    function mine(uint256 nonce) external returns (bool) {
        require(totalSupply < maxSupply, "max supply reached");

        bytes32 header = keccak256(abi.encodePacked(nonce, msg.sender, blockhash(block.number - 1)));
        bytes32 headerHash = keccak256(abi.encodePacked(header)); // double hash optional
        bytes32 solHash = headerHash;

        // prevent replay of same solution
        require(!solutionUsed[solHash], "solution already used");

        // check target: interpret hash as uint256
        uint256 hashVal = uint256(solHash);
        if (hashVal > target) {
            return false; // not enough work
        }

        // success: mark used and mint reward
        solutionUsed[solHash] = true;

        uint256 reward = currentReward();
        if (reward == 0) return false;

        // clamp minting to maxSupply
        uint256 mintAmount = reward;
        if (totalSupply + mintAmount > maxSupply) {
            mintAmount = maxSupply - totalSupply;
        }

        totalSupply += mintAmount;
        balanceOf[msg.sender] += mintAmount;

        epochCount += 1;

        emit Mined(msg.sender, mintAmount, solHash, epochCount);
        emit Transfer(address(0), msg.sender, mintAmount);

        return true;
    }

    /// @notice Basic transfer; minimal ERC20 style
    function transfer(address to, uint256 amount) external returns (bool) {
        require(balanceOf[msg.sender] >= amount, "balance");
        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;
        emit Transfer(msg.sender, to, amount);
        return true;
    }

    /// @notice Owner can update target (difficulty), lower target => harder
    function setTarget(uint256 newTarget) external onlyOwner {
        emit TargetUpdated(target, newTarget);
        target = newTarget;
    }

    /// @notice Owner can update halving interval (careful)
    function setHalvingInterval(uint256 newInterval) external onlyOwner {
        emit HalvingIntervalUpdated(halvingInterval, newInterval);
        halvingInterval = newInterval;
    }

    /// @notice rescue accidentally sent ERC20 tokens (if any)
    function rescueERC20(address tokenAddr, address to, uint256 amount) external onlyOwner {
        // minimal IERC20 call
        (bool success, bytes memory data) = tokenAddr.call(abi.encodeWithSignature("transfer(address,uint256)", to, amount));
        require(success && (data.length == 0 || abi.decode(data, (bool))), "rescue failed");
    }

    /// @notice change owner
    function transferOwnership(address newOwner) external onlyOwner {
        owner = newOwner;
    }
}
