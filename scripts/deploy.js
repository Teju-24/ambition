const hre = require("hardhat");

async function main() {
  const [deployer] = await hre.ethers.getSigners();

  console.log("Deploying Smart City Governance contract with account:", deployer.address);

  const SmartCityGovernance = await hre.ethers.getContractFactory("SmartCityGovernance");
  const smartCityGovernance = await SmartCityGovernance.deploy();

  await smartCityGovernance.deployed();

  console.log("Smart City Governance deployed to:", smartCityGovernance.address);
}

main()
  .then(() => process.exit(0))
  .catch(error => {
    console.error(error);
    process.exit(1);
  });
