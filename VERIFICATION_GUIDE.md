# Contract Verification Guide

## Quick Verification (Once you have API key)

### Step 1: Add API Key to .env
```bash
# Open .env and add:
BASESCAN_API_KEY=YOUR_API_KEY_HERE
```

### Step 2: Verify Contracts

Run these commands one by one:

#### Verify MockIDRX
```bash
npx hardhat verify --network base-sepolia 0x47B320A4ED999989AE3065Be28B208f177a7546D
```

#### Verify ArtistIdentity
```bash
npx hardhat verify --network base-sepolia 0xd8EcF5D6D77bF2852c5e9313F87f31cc99c38dE9
```

#### Verify CampaignRegistry
```bash
npx hardhat verify --network base-sepolia 0xecB93f03515DE67EA43272797Ea8eDa059985894 0xd8EcF5D6D77bF2852c5e9313F87f31cc99c38dE9 0x47B320A4ED999989AE3065Be28B208f177a7546D 0xADd5E67b54F3AaA8499fE546b301b7D6cc68419d 1000000
```

## Get Basescan API Key

1. Visit: https://basescan.org/register
2. Create account (free)
3. Go to: https://basescan.org/myapikey
4. Click "Add" to create API key
5. Copy the key

## Expected Output

When successful, you'll see:
```
Successfully submitted source code for contract
contracts/MockIDRX.sol:MockIDRX at 0x47B320A4ED999989AE3065Be28B208f177a7546D
for verification on the block explorer. Waiting for verification result...

Successfully verified contract MockIDRX on the block explorer.
https://sepolia.basescan.org/address/0x47B320A4ED999989AE3065Be28B208f177a7546D#code
```

## Troubleshooting

### "Invalid API Key"
- Double-check your API key in .env
- Make sure there are no quotes around the key
- No spaces before or after the key

### "Already Verified"
- Great! Contract is already verified
- Check the block explorer link

### "Constructor Arguments Mismatch"
- Make sure you're using the exact constructor arguments from deployment
- For CampaignRegistry, the arguments are:
  1. ArtistIdentity address: 0xd8EcF5D6D77bF2852c5e9313F87f31cc99c38dE9
  2. IDRX address: 0x47B320A4ED999989AE3065Be28B208f177a7546D
  3. Platform wallet: 0xADd5E67b54F3AaA8499fE546b301b7D6cc68419d
  4. Creation fee: 1000000

## Alternative: Sourcify Verification (No API Key Needed)

Update hardhat.config.ts to enable Sourcify:

```typescript
etherscan: {
  apiKey: {
    "base-sepolia": process.env.BASESCAN_API_KEY || "abc",
  },
  // Add this:
  customChains: [...],
},
sourcify: {
  enabled: true
}
```

Then run verification - it will use Sourcify automatically.
