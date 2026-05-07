// ============================================================================
// BROWNFIELD SCENARIO — E-Commerce Platform (Contoso Retail)
// ============================================================================
// Context: Contoso Retail has a running production e-commerce platform.
// A developer opens a PR to add a new "order-processing" VM and scale out
// the existing web tier VMSS. The IaC BPA catches resiliency gaps in the
// *changed* resources before they merge and deploy.
// ============================================================================

param location string = resourceGroup().location
param environment string = 'production'

@secure()
param adminPassword string

// ─── Existing networking (already deployed, referenced) ───────────────────────

resource vnet 'Microsoft.Network/virtualNetworks@2023-09-01' existing = {
  name: 'vnet-contoso-prod-westus3'
}

resource snetWeb 'Microsoft.Network/virtualNetworks/subnets@2023-09-01' existing = {
  parent: vnet
  name: 'snet-web-tier'
}

resource snetApp 'Microsoft.Network/virtualNetworks/subnets@2023-09-01' existing = {
  parent: vnet
  name: 'snet-app-tier'
}

resource snetData 'Microsoft.Network/virtualNetworks/subnets@2023-09-01' existing = {
  parent: vnet
  name: 'snet-data-tier'
}

// ─── CHANGE 1: New order-processing VM (developer added in this PR) ──────────

resource nicOrderProcessor 'Microsoft.Network/networkInterfaces@2023-09-01' = {
  name: 'nic-vm-order-processor-01'
  location: location
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          subnet: {
            id: snetApp.id
          }
          privateIPAllocationMethod: 'Dynamic'
        }
      }
    ]
  }
}

resource nicOrderProcessor02 'Microsoft.Network/networkInterfaces@2023-09-01' = {
  name: 'nic-vm-order-processor-02'
  location: location
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          subnet: {
            id: snetApp.id
          }
          privateIPAllocationMethod: 'Dynamic'
        }
      }
    ]
  }
}

resource vmOrderProcessor01 'Microsoft.Compute/virtualMachines@2024-03-01' = {
  name: 'vm-order-processor-01'
  location: location
  properties: {
    hardwareProfile: {
      vmSize: 'Standard_E8s_v5'
    }
    storageProfile: {
      imageReference: {
        publisher: 'MicrosoftWindowsServer'
        offer: 'WindowsServer'
        sku: '2022-datacenter-azure-edition'
        version: 'latest'
      }
      osDisk: {
        name: 'osdisk-vm-order-processor-01'
        createOption: 'FromImage'
        managedDisk: {
          storageAccountType: 'Premium_LRS'
        }
      }
      dataDisks: [
        {
          lun: 0
          name: 'datadisk-orders-01'
          createOption: 'Empty'
          diskSizeGB: 512
          managedDisk: {
            storageAccountType: 'Premium_LRS'
          }
        }
        {
          lun: 1
          name: 'datadisk-orders-logs-01'
          createOption: 'Empty'
          diskSizeGB: 256
          managedDisk: {
            storageAccountType: 'StandardSSD_LRS'
          }
        }
      ]
    }
    osProfile: {
      computerName: 'orderproc01'
      adminUsername: 'contosoAdmin'
      adminPassword: adminPassword
      windowsConfiguration: {
        enableAutomaticUpdates: true
        patchSettings: {
          patchMode: 'AutomaticByPlatform'
        }
      }
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: nicOrderProcessor.id
        }
      ]
    }
    diagnosticsProfile: {
      bootDiagnostics: {
        enabled: true
      }
    }
  }
  tags: {
    environment: environment
    application: 'order-processing'
    team: 'backend-services'
    costCenter: 'CC-4521'
  }
}

resource vmOrderProcessor02 'Microsoft.Compute/virtualMachines@2024-03-01' = {
  name: 'vm-order-processor-02'
  location: location
  properties: {
    hardwareProfile: {
      vmSize: 'Standard_E8s_v5'
    }
    storageProfile: {
      imageReference: {
        publisher: 'MicrosoftWindowsServer'
        offer: 'WindowsServer'
        sku: '2022-datacenter-azure-edition'
        version: 'latest'
      }
      osDisk: {
        name: 'osdisk-vm-order-processor-02'
        createOption: 'FromImage'
        managedDisk: {
          storageAccountType: 'Premium_LRS'
        }
      }
      dataDisks: [
        {
          lun: 0
          name: 'datadisk-orders-02'
          createOption: 'Empty'
          diskSizeGB: 512
          managedDisk: {
            storageAccountType: 'Premium_LRS'
          }
        }
        {
          lun: 1
          name: 'datadisk-orders-logs-02'
          createOption: 'Empty'
          diskSizeGB: 256
          managedDisk: {
            storageAccountType: 'StandardSSD_LRS'
          }
        }
      ]
    }
    osProfile: {
      computerName: 'orderproc02'
      adminUsername: 'contosoAdmin'
      adminPassword: adminPassword
      windowsConfiguration: {
        enableAutomaticUpdates: true
        patchSettings: {
          patchMode: 'AutomaticByPlatform'
        }
      }
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: nicOrderProcessor02.id
        }
      ]
    }
    diagnosticsProfile: {
      bootDiagnostics: {
        enabled: true
      }
    }
  }
  tags: {
    environment: environment
    application: 'order-processing'
    team: 'backend-services'
    costCenter: 'CC-4521'
  }
}

// ─── CHANGE 2: Scaling out web tier VMSS ─────────────────────────────────────

resource vmssWebTier 'Microsoft.Compute/virtualMachineScaleSets@2024-03-01' = {
  zones: ['1', '2', '3']

  name: 'vmss-contoso-web-prod'
  location: location
  sku: {
    name: 'Standard_D4s_v5'
    tier: 'Standard'
    capacity: 3
  }
  properties: {
    overprovision: true
    upgradePolicy: {
      mode: 'Rolling'
      rollingUpgradePolicy: {
        maxBatchInstancePercent: 20
        maxUnhealthyInstancePercent: 20
        maxUnhealthyUpgradedInstancePercent: 5
        pauseTimeBetweenBatches: 'PT2S'
      }
    }
    virtualMachineProfile: {
      storageProfile: {
        imageReference: {
          publisher: 'Canonical'
          offer: '0001-com-ubuntu-server-jammy'
          sku: '22_04-lts-gen2'
          version: 'latest'
        }
        osDisk: {
          createOption: 'FromImage'
          managedDisk: {
            storageAccountType: 'Premium_LRS'
          }
        }
      }
      osProfile: {
        computerNamePrefix: 'webvm'
        adminUsername: 'contosoAdmin'
        adminPassword: adminPassword
      }
      networkProfile: {
        networkInterfaceConfigurations: [
          {
            name: 'nic-web'
            properties: {
              primary: true
              ipConfigurations: [
                {
                  name: 'ipconfig1'
                  properties: {
                    subnet: {
                      id: snetWeb.id
                    }
                    loadBalancerBackendAddressPools: [
                      {
                        id: '/subscriptions/d978fb46-d408-4e80-b1a1-db3bb535cfba/resourceGroups/rg-contoso-prod/providers/Microsoft.Network/loadBalancers/lb-contoso-web/backendAddressPools/web-pool'
                      }
                    ]
                  }
                }
              ]
            }
          }
        ]
      }
      extensionProfile: {
        extensions: [
          {
            name: 'HealthExtension'
            properties: {
              publisher: 'Microsoft.ManagedServices'
              type: 'ApplicationHealthLinux'
              typeHandlerVersion: '1.0'
              autoUpgradeMinorVersion: true
              settings: {
                protocol: 'http'
                port: 80
                requestPath: '/health'
              }
            }
          }
        ]
      }
    }
    automaticRepairsPolicy: {
      enabled: true
      gracePeriod: 'PT10M'
    }
  }
  tags: {
    environment: environment
    application: 'web-frontend'
    team: 'platform-engineering'
    costCenter: 'CC-4500'
  }
}
