# Contoso Retail — E-Commerce Infrastructure

Production infrastructure for Contoso Retail's e-commerce platform deployed on Azure VMs and VMSS.

## Architecture

| Tier | Resource | SKU | Purpose |
|------|----------|-----|----------|
| Web | VMSS (6 instances) | Standard_D4s_v5 | Frontend web servers behind LB |
| App | VM | Standard_E8s_v5 | Order processing service |
| Data | VM (existing) | — | SQL Server (pre-deployed) |

## Deployment

Infrastructure is deployed via GitHub Actions on push to `main`.

### Prerequisites

- Azure subscription with pre-created networking (VNet, subnets, LB)
- GitHub Actions secrets configured:
  - `AZURE_CLIENT_ID` — Service principal / federated identity
  - `AZURE_TENANT_ID` — Azure AD tenant
  - `VM_ADMIN_PASSWORD` — VM administrator password

### CI/CD Pipeline

| Stage | Trigger | Action |
|-------|---------|--------|
| Validate | Every PR | Bicep lint + what-if |
| Deploy | Push to main | `az deployment group create` |

## Resource Group

- **Name**: `rg-contoso-prod`
- **Region**: `westus3`
- **Subscription**: `d978fb46-d408-4e80-b1a1-db3bb535cfba`
