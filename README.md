# AI Legal Document Analyzer

A Clarity smart contract project that leverages blockchain technology for legal document analysis and risk assessment.

## Project Overview

The AI Legal Document Analyzer system helps users understand legal documents in plain language. It highlights concerning clauses, compares contract terms against standard practices, and flags unfavorable conditions. This enables users to understand lease agreements, employment contracts, and terms of service without expensive lawyers, while including negotiation suggestions and clause-by-clause explanations.

## Components

The project consists of two main contracts:

1. **Document Parsing Engine Contract**: Handles document input, extraction, and structural analysis. The contract manages document metadata, performs document classification, and organizes document segments into a structured format.

2. **Risk Assessment Analyzer Contract**: Analyzes document content for potential risks, generates plain-language summaries, identifies unusual provisions, and suggests alternative language for negotiation.

## Technology Stack

- **Blockchain**: Built on the Stacks blockchain
- **Smart Contract Language**: Clarity
- **Development Tools**: Clarinet for local development and testing

## Key Features

- Document metadata storage and classification
- Legal document parsing and segmentation
- Risk assessment and comparison against industry standards
- Plain language explanation generation
- Negotiation suggestion system

## Getting Started

To set up the project locally:

1. Install Clarinet: [Installation Guide](https://github.com/hirosystems/clarinet)
2. Clone this repository
3. Run `clarinet check` to validate contracts
4. Run tests with `npm test`

## License

This project is open source and available under [MIT License](LICENSE).