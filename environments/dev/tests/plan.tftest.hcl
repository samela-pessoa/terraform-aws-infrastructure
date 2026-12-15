mock_provider "aws" {}

run "plan_dev" {
  command = plan

  assert {
    condition     = length(module.vpc.subnet_ids) == 3
    error_message = "Esperadas três subnets."
  }

  assert {
    condition     = length(module.instance.instance_ids) == 1
    error_message = "Esperada uma instância."
  }

  assert {
    condition     = length(module.eks_cluster.eks_node_group_arns) == 1
    error_message = "Esperado um node group."
  }
}
