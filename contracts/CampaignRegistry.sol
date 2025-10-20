// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "./ArtistIdentity.sol";
import "./CampaignContract.sol";
import "./interfaces/ICampaignContract.sol";

contract CampaignRegistry {
    error InvalidAddress();
    error InsufficientIDRXBalance();
    error InsufficientIDRXAllowance();
    error InvalidInput();
    error NotOwner();
    error NotRegisteredArtist();
    error InvalidIPFSHash();
    error InvalidTargetAmount();
    error InvalidDuration();
    error DurationTooLong();
    error FunderShareTooHigh();
    error NoTiersProvided();
    error TooManyTiers();
    error InvalidArtistTokenName();
    error InvalidCampaignNFTName();
    error PlatformWalletNotSet();
    error InvalidTierThreshold();
    error InvalidTierProfitPercent();
    error TierProfitPercentTooHigh();
    error EmptyTierName();
    error TiersNotAscending();
    error TierProfitNotAscending();
    error TransferFailed();
    error CampaignDoesNotExist();
    error CampaignNotFound();
    error InvalidCampaignAddress();

    ArtistIdentity public immutable artistIdentity;
    IERC20 public IDRX;
    address public platformWallet;
    address public owner;

    uint256 public campaignCounter;
    uint256 public campaignCreationFee; 

    mapping(uint256 => address) public campaignContracts;
    mapping(address => uint256[]) public artistCampaigns;
    mapping(address => uint256) public campaignIdByAddress;

    event CampaignCreated(
        uint256 indexed campaignId,
        address indexed artist,
        address indexed campaignContract,
        string ipfsHash,
        uint256 targetAmount
    );

    event CampaignCreationFeeUpdated(uint256 newFee);
    event PlatformWalletUpdated(address indexed newPlatformWallet);
    event IDRXAddressUpdated(address indexed newIDRXAddress);
    event OwnershipTransferred(
        address indexed previousOwner,
        address indexed newOwner
    );

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner();
        _;
    }

    modifier onlyRegisteredArtist() {
        if (!artistIdentity.isRegisteredArtist(msg.sender)) revert NotRegisteredArtist();
        _;
    }

    constructor(
        address _artistIdentity,
        address _idrxToken,
        address _platformWallet,
        uint256 _campaignCreationFee
    ) {
        if(_artistIdentity == address(0) || _idrxToken == address(0) || _platformWallet == address(0)) {
            revert InvalidAddress();
        }

        artistIdentity = ArtistIdentity(_artistIdentity);
        IDRX = IERC20(_idrxToken);
        platformWallet = _platformWallet;
        campaignCreationFee = _campaignCreationFee;
        owner = msg.sender;
    }

    function createCampaign(
        string memory ipfsHash,
        uint256 targetAmount,
        uint256 duration,
        uint256 funderSharePercent,
        ICampaignContract.Tier[] memory tiers,
        string memory artistTokenName,
        string memory campaignNftName
    ) external onlyRegisteredArtist returns (address campaignContract) {
        if (bytes(ipfsHash).length == 0) revert InvalidIPFSHash();
        if (targetAmount == 0) revert InvalidTargetAmount();
        if (duration == 0) revert InvalidDuration();
        if (duration > 365 days) revert DurationTooLong();
        if (funderSharePercent > 50) revert FunderShareTooHigh();
        if (tiers.length == 0) revert NoTiersProvided();
        if (tiers.length > 10) revert TooManyTiers();
        if (bytes(artistTokenName).length == 0) revert InvalidArtistTokenName();
        if (bytes(campaignNftName).length == 0) revert InvalidCampaignNFTName();
        if (platformWallet == address(0)) revert PlatformWalletNotSet();

        for (uint256 i = 0; i < tiers.length; i++) {
            if (tiers[i].threshold == 0) revert InvalidTierThreshold();
            if (tiers[i].profitPercent == 0) revert InvalidTierProfitPercent();
            if (tiers[i].profitPercent > 100) revert TierProfitPercentTooHigh();
            if (bytes(tiers[i].name).length == 0) revert EmptyTierName();
            if (i > 0) {
                if (tiers[i].threshold <= tiers[i - 1].threshold) revert TiersNotAscending();
                if (tiers[i].profitPercent < tiers[i - 1].profitPercent) revert TierProfitNotAscending();
            }
        }

        if (campaignCreationFee > 0) {
            if (IDRX.balanceOf(msg.sender) < campaignCreationFee) revert InsufficientIDRXBalance();
            if (IDRX.allowance(msg.sender, address(this)) < campaignCreationFee) revert InsufficientIDRXAllowance();
            if (!IDRX.transferFrom(msg.sender, platformWallet, campaignCreationFee)) revert TransferFailed();
        }

        uint256 deadline = block.timestamp + duration;

        campaignContract = address(
            new CampaignContract(
                address(artistIdentity),
                address(IDRX),
                msg.sender,
                funderSharePercent,
                ipfsHash,
                targetAmount,
                deadline,
                platformWallet,
                tiers,
                artistTokenName,
                campaignNftName
            )
        );

        uint256 campaignId = campaignCounter;
        campaignContracts[campaignId] = campaignContract;
        artistCampaigns[msg.sender].push(campaignId);
        campaignIdByAddress[campaignContract] = campaignId;

        emit CampaignCreated(
            campaignId,
            msg.sender,
            campaignContract,
            ipfsHash,
            targetAmount
        );

        campaignCounter++;

        return campaignContract;
    }

    function getCampaignContract(uint256 campaignId)
        external
        view
        returns (address)
    {
        if (campaignId >= campaignCounter) revert CampaignDoesNotExist();
        return campaignContracts[campaignId];
    }

    function getTotalCampaigns() external view returns (uint256) {
        return campaignCounter;
    }

    function getArtistCampaigns(address artist)
        external
        view
        returns (uint256[] memory)
    {
        if (artist == address(0)) revert InvalidAddress();
        return artistCampaigns[artist];
    }

    function getCampaignId(address campaignContract)
        external
        view
        returns (uint256)
    {
        if (campaignContract == address(0)) revert InvalidCampaignAddress();
        return campaignIdByAddress[campaignContract];
    }

    function getCampaignDetails(uint256 campaignId)
        external
        view
        returns (
            ICampaignContract.CampaignData memory campaignData,
            address campaignContract
        )
    {
        if (campaignId >= campaignCounter) revert CampaignDoesNotExist();
        if (campaignContracts[campaignId] == address(0)) revert CampaignNotFound();

        campaignContract = campaignContracts[campaignId];
        ICampaignContract campaign = ICampaignContract(campaignContract);
        campaignData = campaign.getCampaignData();
    }

    function getAllActiveCampaigns()
        external
        view
        returns (
            uint256[] memory campaignIds,
            address[] memory campaignAddresses,
            ICampaignContract.CampaignData[] memory campaignDataArray
        )
    {
        uint256 activeCount = 0;
        for (uint256 i = 0; i < campaignCounter; i++) {
            if (campaignContracts[i] != address(0)) {
                ICampaignContract campaign = ICampaignContract(
                    campaignContracts[i]
                );
                ICampaignContract.CampaignData memory data = campaign
                    .getCampaignData();
                if (
                    data.status == ICampaignContract.CampaignStatus.ONGOING &&
                    block.timestamp < data.deadline
                ) {
                    activeCount++;
                }
            }
        }

        // Second pass: populate arrays
        campaignIds = new uint256[](activeCount);
        campaignAddresses = new address[](activeCount);
        campaignDataArray = new ICampaignContract.CampaignData[](activeCount);

        uint256 index = 0;
        for (uint256 i = 0; i < campaignCounter; i++) {
            if (campaignContracts[i] != address(0)) {
                ICampaignContract campaign = ICampaignContract(
                    campaignContracts[i]
                );
                ICampaignContract.CampaignData memory data = campaign
                    .getCampaignData();
                if (
                    data.status == ICampaignContract.CampaignStatus.ONGOING &&
                    block.timestamp < data.deadline
                ) {
                    campaignIds[index] = i;
                    campaignAddresses[index] = campaignContracts[i];
                    campaignDataArray[index] = data;
                    index++;
                }
            }
        }
    }

    function getArtistActiveCampaigns(address artist)
        external
        view
        returns (
            uint256[] memory campaignIds,
            address[] memory campaignAddresses,
            ICampaignContract.CampaignData[] memory campaignDataArray
        )
    {
        uint256[] memory allArtistCampaigns = artistCampaigns[artist];

        uint256 activeCount = 0;
        for (uint256 i = 0; i < allArtistCampaigns.length; i++) {
            uint256 campaignId = allArtistCampaigns[i];
            if (campaignContracts[campaignId] != address(0)) {
                ICampaignContract campaign = ICampaignContract(
                    campaignContracts[campaignId]
                );
                ICampaignContract.CampaignData memory data = campaign
                    .getCampaignData();
                if (
                    data.status == ICampaignContract.CampaignStatus.ONGOING &&
                    block.timestamp < data.deadline
                ) {
                    activeCount++;
                }
            }
        }

        // Second pass: populate arrays
        campaignIds = new uint256[](activeCount);
        campaignAddresses = new address[](activeCount);
        campaignDataArray = new ICampaignContract.CampaignData[](activeCount);

        uint256 index = 0;
        for (uint256 i = 0; i < allArtistCampaigns.length; i++) {
            uint256 campaignId = allArtistCampaigns[i];
            if (campaignContracts[campaignId] != address(0)) {
                ICampaignContract campaign = ICampaignContract(
                    campaignContracts[campaignId]
                );
                ICampaignContract.CampaignData memory data = campaign
                    .getCampaignData();
                if (
                    data.status == ICampaignContract.CampaignStatus.ONGOING &&
                    block.timestamp < data.deadline
                ) {
                    campaignIds[index] = campaignId;
                    campaignAddresses[index] = campaignContracts[campaignId];
                    campaignDataArray[index] = data;
                    index++;
                }
            }
        }
    }

    function campaignExists(uint256 campaignId) external view returns (bool) {
        return
            campaignId < campaignCounter &&
            campaignContracts[campaignId] != address(0);
    }

    function setPlatformWallet(address _platformWallet) external onlyOwner {
        if (_platformWallet == address(0)) revert InvalidAddress();
        platformWallet = _platformWallet;
        emit PlatformWalletUpdated(_platformWallet);
    }

    function setIDRXAddress(address _idrxToken) external onlyOwner {
        if (_idrxToken == address(0)) revert InvalidAddress();
        IDRX = IERC20(_idrxToken);
        emit IDRXAddressUpdated(_idrxToken);
    }

    function setCampaignCreationFee(uint256 _newFee) external onlyOwner {
        campaignCreationFee = _newFee;
        emit CampaignCreationFeeUpdated(_newFee);
    }

    function withdrawFees() external onlyOwner {
        uint256 balance = IDRX.balanceOf(address(this));
        if (balance > 0) {
            if (!IDRX.transfer(owner, balance)) revert TransferFailed();
        }
    }

}
