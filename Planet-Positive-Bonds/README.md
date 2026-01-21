# Green Bond DeFi Platform

## Overview

A decentralized platform built on Clarity smart contracts for issuing, trading, and managing environmentally-focused bonds. The platform enables transparent green finance with automated interest payments, environmental impact tracking, and third-party verification mechanisms.

## Features

### Core Functionality

- **Bond Issuance**: Authorized issuers can create green bonds with customizable parameters including target capital, interest rates, and environmental targets
- **Investment Management**: Investors can purchase bond units with automated position tracking
- **Interest Payments**: Quarterly interest payments that investors can claim on their holdings
- **Principal Redemption**: Full principal repayment at bond maturity
- **Environmental Impact Tracking**: Structured reporting system for carbon offsets, energy savings, and water conservation
- **Third-Party Verification**: Independent auditor certification for projects and impact reports

### Access Control

- **Platform Administrator**: Full system access and role management
- **Approved Issuers**: Authorization required to create new green bonds
- **Verified Auditors**: Certification authority for projects and impact reports
- **Investors**: Any address can invest in active bonds

## Technical Specifications

### Constants and Limits

- Minimum investment amount: 1,000,000 micro-STX
- Bond duration range: 30 to 365 days (in seconds)
- Maximum fundraising target: 1,000,000,000,000 micro-STX
- Maximum annual interest rate: 20% (2000 basis points)
- Quarterly payment interval: 90 days (7,776,000 seconds)
- Maximum platform fee: 10% (1000 basis points)
- Default platform fee: 0.5% (50 basis points)

### Data Structures

#### Green Bonds Map
Stores comprehensive bond information including issuer details, financial terms, environmental targets, and verification status.

#### Bond Investments Map
Tracks individual investor positions with investment amounts, purchase timestamps, and payment history.

#### Impact Reports Map
Records environmental metrics by reporting period including carbon offsets, energy savings, and water conservation.

#### Payment History Map
Maintains historical records of all interest payment distributions.

### Error Codes

- `u100`: Unauthorized access
- `u101`: Bond not found
- `u102`: Bond already exists
- `u103`: Insufficient funds
- `u104`: Bond not active
- `u105`: Bond already matured
- `u106`: Investment too small
- `u107`: Project not verified
- `u108`: Invalid maturity date
- `u109`: Bond oversubscribed
- `u110`: Impact already reported
- `u111`: Invalid impact data
- `u112`: Coupon already paid
- `u113`: Invalid input
- `u114`: Invalid bond ID

## Public Functions

### Administrative Functions

**grant-issuer-role**
```clarity
(grant-issuer-role (issuer-principal principal))
```
Grants bond issuance authorization to a new principal. Requires platform administrator privileges.

**grant-auditor-role**
```clarity
(grant-auditor-role (auditor-principal principal))
```
Grants auditor authorization to a new principal. Requires platform administrator privileges.

**update-platform-fee**
```clarity
(update-platform-fee (new-fee-rate-bps uint))
```
Updates the platform fee rate in basis points. Requires platform administrator privileges.

### Bond Lifecycle Functions

**issue-green-bond**
```clarity
(issue-green-bond 
  (project-name (string-utf8 100))
  (project-description (string-utf8 500))
  (target-capital uint)
  (interest-rate-bps uint)
  (bond-duration-seconds uint)
  (project-category (string-ascii 50))
  (environmental-target uint))
```
Creates a new green bond with specified parameters. Requires approved issuer status.

**invest-in-bond**
```clarity
(invest-in-bond (bond-id uint) (investment-amount uint))
```
Allows investors to purchase bond units. Validates minimum investment and bond capacity.

**mark-bond-matured**
```clarity
(mark-bond-matured (bond-id uint))
```
Marks a bond as matured when the maturity date is reached. Must be called by the bond issuer.

**redeem-bond-principal**
```clarity
(redeem-bond-principal (bond-id uint))
```
Allows investors to redeem their principal investment at bond maturity.

### Payment Functions

**claim-interest-payment**
```clarity
(claim-interest-payment (bond-id uint))
```
Enables investors to claim quarterly interest payments on their holdings.

### Verification Functions

**verify-environmental-project**
```clarity
(verify-environmental-project (bond-id uint))
```
Certifies the legitimacy of an environmental project. Requires verified auditor status.

**submit-impact-report**
```clarity
(submit-impact-report 
  (bond-id uint) 
  (period-number uint)
  (carbon-offset-metric-tons uint)
  (energy-saved-kilowatt-hours uint)
  (water-saved-liters uint))
```
Submits environmental impact metrics for a reporting period. Must be called by bond issuer.

**audit-impact-report**
```clarity
(audit-impact-report (bond-id uint) (period-number uint))
```
Audits and certifies an environmental impact report. Requires verified auditor status.

## Read-Only Functions

**get-bond-details**
```clarity
(get-bond-details (bond-id uint))
```
Retrieves complete bond information including all financial and environmental parameters.

**get-investment-position**
```clarity
(get-investment-position (bond-id uint) (holder-principal principal))
```
Returns an investor's position details for a specific bond.

**get-impact-report**
```clarity
(get-impact-report (bond-id uint) (period-number uint))
```
Retrieves environmental impact data for a specified reporting period.

**get-payment-record**
```clarity
(get-payment-record (bond-id uint) (payment-period uint))
```
Returns payment history for a specific distribution period.

**calculate-quarterly-payment**
```clarity
(calculate-quarterly-payment (bond-id uint) (holder-principal principal))
```
Calculates the quarterly interest payment amount for an investor's position.

**is-authorized-issuer**
```clarity
(is-authorized-issuer (user-principal principal))
```
Checks if a principal has issuer privileges.

**is-authorized-auditor**
```clarity
(is-authorized-auditor (user-principal principal))
```
Checks if a principal has auditor privileges.

**get-platform-statistics**
```clarity
(get-platform-statistics)
```
Returns aggregated platform metrics including total bonds issued and capital deployed.

## Usage Example

### Issuing a Green Bond

1. Obtain issuer authorization from platform administrator
2. Call `issue-green-bond` with project details, funding target, interest rate, duration, and environmental goals
3. Receive bond ID for tracking and management

### Investing in a Bond

1. Identify desired bond using `get-bond-details`
2. Ensure investment meets minimum requirements
3. Call `invest-in-bond` with bond ID and investment amount
4. Platform fee is automatically deducted and net investment is recorded

### Claiming Interest

1. Wait for quarterly payment interval (90 days) to elapse
2. Call `claim-interest-payment` with bond ID
3. Receive calculated interest payment based on holdings and rate

### Environmental Reporting

1. Bond issuer submits impact data using `submit-impact-report`
2. Authorized auditor reviews and certifies using `audit-impact-report`
3. Impact data becomes available to all stakeholders

## Security Considerations

- All monetary transactions are validated for overflow/underflow protection
- Role-based access control prevents unauthorized operations
- Bond capacity limits prevent over-subscription
- Time-based validations ensure proper payment intervals
- Input validation on all public functions
- Contract-level fund management for investor protection

## Platform Economics

Interest payments are calculated quarterly using the formula:
```
Quarterly Payment = (Principal * Annual Rate) / 40000
```
Where the annual rate is expressed in basis points (1 basis point = 0.01%).

Platform fees are deducted at investment time:
```
Platform Fee = (Investment Amount * Fee Rate) / 10000
Net Investment = Investment Amount - Platform Fee
```