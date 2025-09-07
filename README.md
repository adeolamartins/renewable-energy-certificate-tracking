# Renewable Energy Certificate Tracking Platform

A decentralized platform for tracking and trading Renewable Energy Certificates (RECs) built on the Stacks blockchain using Clarity smart contracts. This system provides transparent verification and trading of renewable energy production certificates.

## Overview

The Renewable Energy Certificate Tracking Platform consists of two main smart contracts:

1. **Energy Producer Registry Contract** - Manages the registration and verification of renewable energy producers
2. **REC Marketplace Contract** - Facilitates the creation, trading, and retirement of Renewable Energy Certificates

## Features

### Energy Producer Registry Contract
- **Producer Registration**: Renewable energy producers can register with detailed facility information
- **Verification System**: Multi-level verification process for energy producers
- **Capacity Tracking**: Track installed capacity and energy production metrics
- **Technology Classification**: Support for various renewable technologies (solar, wind, hydro, etc.)
- **Geographic Information**: Location-based tracking for regional compliance
- **Certification Management**: Track regulatory certifications and standards compliance

### REC Marketplace Contract  
- **REC Issuance**: Verified producers can mint RECs based on actual energy production
- **Trading System**: Peer-to-peer trading of RECs with transparent pricing
- **Vintage Tracking**: Track RECs by production date for compliance requirements
- **Retirement System**: Permanent retirement of RECs for environmental claims
- **Batch Operations**: Support for bulk REC operations
- **Compliance Reporting**: Generate reports for regulatory compliance

## Technical Architecture

### Smart Contracts
- **Language**: Clarity (Stacks blockchain)
- **Standards**: Custom REC standards with full transparency
- **Security**: Multi-signature approval for critical operations
- **Scalability**: Optimized for high-volume REC transactions

### Key Components
- Producer registration and verification workflows
- REC minting based on verified energy production
- Marketplace for transparent REC trading
- Retirement tracking for compliance reporting
- Integration with energy production monitoring systems

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Stacks smart contract development tool
- [Node.js](https://nodejs.org/) (v16 or later)
- [Git](https://git-scm.com/)

### Setup
1. Clone the repository:
```bash
git clone https://github.com/adeolamartins/renewable-energy-certificate-tracking.git
cd renewable-energy-certificate-tracking
```

2. Install dependencies:
```bash
npm install
```

3. Verify contract syntax:
```bash
clarinet check
```

## Development

### Running Tests
```bash
npm test
```

### Contract Validation
```bash
clarinet check
```

### Local Development
```bash
clarinet console
```

## Contract Deployment

### Testnet Deployment
1. Configure your testnet settings in `settings/Testnet.toml`
2. Deploy contracts:
```bash
clarinet deployments apply -n testnet
```

### Mainnet Deployment
1. Configure mainnet settings in `settings/Mainnet.toml`
2. Deploy contracts:
```bash
clarinet deployments apply -n mainnet
```

## Usage Examples

### Register Energy Producer
```clarity
(contract-call? .energy-producer-registry register-producer 
  "Solar Farm Alpha" 
  "solar" 
  u1000000 
  "California, USA"
)
```

### Issue RECs
```clarity
(contract-call? .rec-marketplace issue-recs 
  u1 
  u50000 
  u2024 
  u1
)
```

### Trade RECs
```clarity
(contract-call? .rec-marketplace create-offer 
  u1000 
  u25000000
)
```

## REC Standards Compliance

### Supported Standards
- **Green-e Energy**: Renewable energy standard compliance
- **EPA Green Power Partnership**: Environmental Protection Agency standards
- **NAREP Standards**: North American renewable energy standards
- **International REC Standards**: Global renewable energy certificate standards

### Verification Process
1. **Producer Registration**: Initial verification of renewable energy facility
2. **Production Verification**: Real-time monitoring of energy production
3. **REC Issuance**: Automated minting based on verified production
4. **Audit Trail**: Complete tracking from generation to retirement

## Energy Production Tracking

### Supported Technologies
- **Solar Photovoltaic**: Utility and distributed solar systems
- **Wind Power**: Onshore and offshore wind facilities  
- **Hydroelectric**: Small and large-scale hydro projects
- **Biomass**: Sustainable biomass energy production
- **Geothermal**: Geothermal energy systems
- **Other**: Additional renewable technologies

### Production Metrics
- **Energy Generation**: kWh production tracking
- **Capacity Factor**: Efficiency measurement
- **Vintage Tracking**: Monthly and annual production periods
- **Geographic Data**: Location-specific production data

## Marketplace Features

### Trading Mechanisms
- **Direct Sales**: Person-to-person REC transactions
- **Auction System**: Competitive bidding for REC batches
- **Forward Contracts**: Future delivery agreements
- **Spot Market**: Immediate REC purchases

### Price Discovery
- **Market Pricing**: Real-time price feeds
- **Historical Data**: Price trend analysis
- **Volume Indicators**: Trading volume statistics
- **Regional Pricing**: Location-based price variations

## Compliance & Reporting

### Regulatory Support
- **State RPS Programs**: Renewable Portfolio Standards compliance
- **Federal Requirements**: EPA and other federal program support
- **Corporate Sustainability**: ESG reporting requirements
- **Carbon Accounting**: Integration with carbon tracking systems

### Reporting Features
- **Certificate Tracking**: Complete REC lifecycle reports
- **Retirement Reports**: Environmental claim documentation
- **Producer Reports**: Generation and revenue analytics
- **Market Reports**: Trading volume and price analytics

## Security Considerations

- **Producer Verification**: Multi-step verification process
- **Production Monitoring**: Integration with verified meter data
- **Smart Contract Security**: Audited contract code
- **Data Integrity**: Immutable records on blockchain
- **Access Control**: Role-based permissions

## Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/new-feature`
3. Make your changes and add tests
4. Run tests: `npm test`
5. Commit your changes: `git commit -m 'Add new feature'`
6. Push to the branch: `git push origin feature/new-feature`
7. Submit a pull request

## Testing

The project includes comprehensive test suites for all contract functions:

- Producer registration and verification tests
- REC issuance and validation tests
- Marketplace trading functionality tests
- Retirement and compliance tests
- Integration tests with external systems

Run the test suite:
```bash
npm test
```

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Support

For support and questions:
- Create an issue on GitHub
- Contact the development team
- Review the documentation in the `/docs` folder

## Roadmap

- [ ] Integration with energy monitoring systems
- [ ] Advanced analytics dashboard
- [ ] Mobile app for producers and buyers
- [ ] API for third-party integrations
- [ ] Multi-chain support
- [ ] AI-powered fraud detection
- [ ] Automated compliance reporting
- [ ] Carbon offset integration

## Acknowledgments

- Stacks Foundation for blockchain infrastructure
- Renewable energy industry standards organizations
- Environmental tracking and verification bodies
- Open source community contributors
- Regulatory bodies for compliance guidance
