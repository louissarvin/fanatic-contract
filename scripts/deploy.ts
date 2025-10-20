import { ethers } from "hardhat";
import * as fs from "fs";
import * as path from "path";

async function main() {
  console.log("🚀 Starting deployment to Lisk Sepolia...\n");

  const [deployer] = await ethers.getSigners();
  console.log("📍 Deploying contracts with account:", deployer.address);

  const balance = await ethers.provider.getBalance(deployer.address);
  console.log("💰 Account balance:", ethers.formatEther(balance), "ETH\n");

  // Read parameters from lisk-sepolia.json if exists
  const parametersPath = path.join(__dirname, "..", "ignition", "parameters", "lisk-sepolia.json");
  let platformWallet = deployer.address;
  let campaignCreationFee = "10000";

  if (fs.existsSync(parametersPath)) {
    const parameters = JSON.parse(fs.readFileSync(parametersPath, "utf-8"));
    platformWallet = parameters.DeployModule?.platformWallet || deployer.address;
    // Use 0x0 address as fallback if needed
    if (platformWallet === "0x0000000000000000000000000000000000000000") {
      platformWallet = deployer.address;
      console.log("⚠️  Using deployer address as platform wallet");
    }
    campaignCreationFee = parameters.DeployModule?.campaignCreationFee || "10000";
  }

  console.log("⚙️  Deployment Parameters:");
  console.log("   Platform Wallet:", platformWallet);
  console.log("   Campaign Creation Fee:", campaignCreationFee, "(with 2 decimals)\n");

  // 1. Deploy MockIDRX
  console.log("📝 Deploying MockIDRX...");
  const MockIDRX = await ethers.getContractFactory("MockIDRX");
  const mockIDRX = await MockIDRX.deploy();
  await mockIDRX.waitForDeployment();
  const mockIDRXAddress = await mockIDRX.getAddress();
  console.log("✅ MockIDRX deployed to:", mockIDRXAddress, "\n");

  // 2. Deploy ArtistIdentity
  console.log("📝 Deploying ArtistIdentity...");
  const ArtistIdentity = await ethers.getContractFactory("ArtistIdentity");
  const artistIdentity = await ArtistIdentity.deploy();
  await artistIdentity.waitForDeployment();
  const artistIdentityAddress = await artistIdentity.getAddress();
  console.log("✅ ArtistIdentity deployed to:", artistIdentityAddress, "\n");

  // 3. Deploy CampaignRegistry
  console.log("📝 Deploying CampaignRegistry...");
  const CampaignRegistry = await ethers.getContractFactory("CampaignRegistry");
  const campaignRegistry = await CampaignRegistry.deploy(
    artistIdentityAddress,
    mockIDRXAddress,
    platformWallet,
    campaignCreationFee
  );
  await campaignRegistry.waitForDeployment();
  const campaignRegistryAddress = await campaignRegistry.getAddress();
  console.log("✅ CampaignRegistry deployed to:", campaignRegistryAddress, "\n");

  // Summary
  console.log("=".repeat(70));
  console.log("🎉 DEPLOYMENT COMPLETE!");
  console.log("=".repeat(70));
  console.log("\n📋 Deployed Contract Addresses:");
  console.log("   MockIDRX:          ", mockIDRXAddress);
  console.log("   ArtistIdentity:    ", artistIdentityAddress);
  console.log("   CampaignRegistry:  ", campaignRegistryAddress);

  console.log("\n🔍 Block Explorer:");
  console.log("   MockIDRX:          https://sepolia-blockscout.lisk.com/address/" + mockIDRXAddress);
  console.log("   ArtistIdentity:    https://sepolia-blockscout.lisk.com/address/" + artistIdentityAddress);
  console.log("   CampaignRegistry:  https://sepolia-blockscout.lisk.com/address/" + campaignRegistryAddress);

  console.log("\n✅ Verify Contracts:");
  console.log(`   npx hardhat verify --network lisk-sepolia ${mockIDRXAddress}`);
  console.log(`   npx hardhat verify --network lisk-sepolia ${artistIdentityAddress}`);
  console.log(`   npx hardhat verify --network lisk-sepolia ${campaignRegistryAddress} ${artistIdentityAddress} ${mockIDRXAddress} ${platformWallet} ${campaignCreationFee}`);

  // Save deployment info
  const deploymentInfo = {
    network: "lisk-sepolia",
    chainId: 4202,
    deployer: deployer.address,
    timestamp: new Date().toISOString(),
    contracts: {
      MockIDRX: mockIDRXAddress,
      ArtistIdentity: artistIdentityAddress,
      CampaignRegistry: campaignRegistryAddress,
    },
    config: {
      platformWallet,
      campaignCreationFee,
    },
    blockExplorer: {
      MockIDRX: `https://sepolia-blockscout.lisk.com/address/${mockIDRXAddress}`,
      ArtistIdentity: `https://sepolia-blockscout.lisk.com/address/${artistIdentityAddress}`,
      CampaignRegistry: `https://sepolia-blockscout.lisk.com/address/${campaignRegistryAddress}`,
    },
    verifyCommands: {
      MockIDRX: `npx hardhat verify --network lisk-sepolia ${mockIDRXAddress}`,
      ArtistIdentity: `npx hardhat verify --network lisk-sepolia ${artistIdentityAddress}`,
      CampaignRegistry: `npx hardhat verify --network lisk-sepolia ${campaignRegistryAddress} ${artistIdentityAddress} ${mockIDRXAddress} ${platformWallet} ${campaignCreationFee}`,
    },
  };

  const deploymentsDir = path.join(__dirname, "..", "deployments");
  if (!fs.existsSync(deploymentsDir)) {
    fs.mkdirSync(deploymentsDir);
  }

  const filename = `lisk-sepolia-${Date.now()}.json`;
  fs.writeFileSync(
    path.join(deploymentsDir, filename),
    JSON.stringify(deploymentInfo, null, 2)
  );

  console.log(`\n📄 Deployment info saved to: deployments/${filename}\n`);
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error("\n❌ Deployment failed:", error);
    process.exit(1);
  });
