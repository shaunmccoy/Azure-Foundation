# Module map

Where each module of the legacy library went. The legacy code was written for Terraform 0.12
and AzureRM 2.0; everything below targets Terraform 1.14+ and AzureRM 5.x. It is a new baseline:
inputs, outputs and resource addresses changed, so existing state cannot be re-pointed at it.

## Application platform

| Legacy module | Now |
| --- | --- |
| `api_management` | `modules/api_management` |
| `app_service_plan` | `modules/service_plan` |
| `app_service` | `modules/web_app` |
| `function_app` | `modules/function_app` |
| `app_service_enviornment` | `modules/app_service_environment` (v3) |
| `application_insights` | `modules/application_insights` |
| `cognitive_services` | `modules/cognitive_account` |
| `kubernetes_service` | `modules/kubernetes_cluster` |
| `web_app_bot` | `modules/bot_service` |
| `event_grid_system` | `modules/event_grid_system_topic` |

## Data

| Legacy module | Now |
| --- | --- |
| `cosmos_database`, `cosmos_database_server`, `cosmos_sql_container` | `modules/cosmosdb_account` |
| `sql_database`, `sqlserver_database`, `sqlserver_aad_admin` | `modules/mssql_server` |
| `sql_synapse` | `modules/synapse_workspace` |
| `data_factory` | `modules/data_factory` |
| `data_brick_workspace` | `modules/databricks_workspace` |
| `machine_learning_workspace` | `modules/machine_learning_workspace` |
| `storage_account`, `storage_account_https_traffic`, `storage_account_privatelink`, `Storage_private_link`, `data_lake_storage` | `modules/storage_account` |
| `terraform_state` | `modules/terraform_state` |

## Compute and build agents

| Legacy module | Now |
| --- | --- |
| `linux_vm` | `modules/linux_vm` |
| `azure_windows_vm` | `modules/windows_vm` |
| `load_balancer` | `modules/load_balancer` |
| `azure_scaleset`, `azure_devops_agents` | `modules/linux_scaleset` |
| `azure_devops_agent_linux` | `modules/devops_agent_linux` |
| `windows_devops_agent_Winrm`, `provisioners/ansible-windowsAgent`, `provisioners/ansible-windowsAgent-configonly` | `modules/devops_agent_windows` |
| `provisioners/ansible` | Not ported. Machines configure themselves at first boot; Terraform no longer connects to them over SSH |

## Identity, security and operations

| Legacy module | Now |
| --- | --- |
| `key_vault`, `key_vault-PrivateLink`, `key_vault_access_policy`, `keyvault_with_permissions` | `modules/key_vault_private` |
| `keyvault_secret` | `modules/key_vault_secrets` |
| `service_principal`, `serviceprincipal_role_assignment` | `modules/service_principal` |
| `singnalfx_integration` | `modules/signalfx_integration` |
| `automation_environment`, `runbook` | `modules/automation_account` |
| `loganalytics_workspace` | `modules/log_analytics` |
| `recovery_vault` | `modules/recovery_vault` |
| `resource_group`, `resource_group_commontags` | `modules/resource_group` |

## Network

| Legacy module | Now |
| --- | --- |
| `nsg` | `modules/network_security_group` |
| `route-table` | `modules/user_defined_routes` |
| `azure_private_endpoint` | `modules/private_endpoint` |
| `azure_container_registry`, `azure_container_registry_output_ID` | `modules/container_registry` |
| Application gateway, public IP (standalone copies) | `modules/application_gateway`, `modules/public_ip` |

## Test deployments

The legacy test configurations became `examples/`, one per module family, each with an offline
test. The three application gateway tests became `examples/static_site_behind_application_gateway`.

## Deliberately not carried over

- Hybrid Automation workers and the Log Analytics agent wiring: the agent was retired in 2024.
- Load balancer NAT pools: replaced by NAT rules with a port range.
- Pipeline YAML and Ansible playbooks that lived beside individual modules.
- ARM template JSON used by the Data Factory, Machine Learning and Event Grid modules: replaced by native resources.
- Organisation-specific naming tables and tag keys: names and tags are inputs.
