# terraform-aws-infrastructure

[![validar](https://github.com/samela-pessoa/terraform-aws-infrastructure/actions/workflows/validar.yml/badge.svg)](https://github.com/samela-pessoa/terraform-aws-infrastructure/actions/workflows/validar.yml)

Ambiente `dev` em AWS com rede, instância EC2 e EKS privado, montado com os módulos de [terraform-aws-modules](https://github.com/samela-pessoa/terraform-aws-modules). Os nomes e valores são fictícios.

## Arquitetura

![Ambiente dev em AWS: VPC em duas zonas, EC2 e node group do EKS em subnets privadas, saída por um NAT Gateway](docs/arquitetura.drawio.svg)

> Arquitetura proposta, desenhada a partir do código. Ainda sem `apply`. Nenhuma seta entra a partir da internet. A sessão do SSM é aberta pelo agente da instância, de dentro para fora.

## Decisões

| Decisão | Motivo | Limite ou troca |
|---|---|---|
| API do EKS só com endpoint privado | A administração do cluster não fica exposta na internet | `kubectl` só funciona de dentro da VPC. Uma regra libera a porta 443 para a faixa da VPC |
| EC2 sem IP público, com acesso por SSM | Dispensa porta 22 aberta e chave SSH | Depende da saída pelo NAT Gateway para falar com o SSM |
| Um NAT Gateway só | Menor custo em `dev` | Se a zona `us-east-1a` cair, a subnet `private-b` perde a saída. Em produção, a recomendação é um por zona |
| EKS com a chave KMS da AWS | O EKS já criptografa os dados da API por padrão desde o Kubernetes 1.28 | A rotação e o acesso à chave ficam com a AWS. O módulo aceita chave própria em `encryption_config` |
| AMI lida do SSM Parameter Store | Usa a Amazon Linux 2023 mais recente | Uma AMI nova faz o plan recriar a instância |
| Bloqueio do estado no próprio S3 (`use_lockfile`) | Dispensa uma tabela no DynamoDB | Exige Terraform 1.10 ou mais novo |
| Ambiente escrito em JSON (`.tf.json`) | Formato escolhido por quem mantém, por ser mais fácil de editar | O `terraform fmt` não confere esses arquivos, e as expressões ficam em texto, como `${var.nome}` |
| Módulos fixados em `v1.0.0` | Uma mudança no módulo só chega aqui quando a tag é trocada | A atualização é manual |

A administração do cluster fica com a identidade que executar o `apply`.

## Estrutura

```text
.github/workflows/validar.yml  # lint, validate e testes em push e pull request para a main
docs/arquitetura.drawio.svg    # desenho da arquitetura, abre e edita no draw.io
environments/dev/
├── main.tf.json               # módulos e ligações entre eles
├── providers.tf.json          # versão do Terraform e do provider
├── .terraform.lock.hcl        # versão e hash exatos do provider
├── backend.tf.json            # estado remoto
├── terraform.tfvars.json      # valores do ambiente
└── tests/plan.tftest.hcl      # plan com provider simulado
```

Um ambiente novo é uma pasta nova em `environments/`, com o próprio estado e os próprios valores.

Os nomes seguem `<tipo>-<aplicação>-<ambiente>`. As tags `empresa`, `produto`, `aplicacao`, `owner`, `centro-custo`, `ambiente` e `managed-by` são montadas uma vez em `locals`.

## Como usar

Para validar, sem login na cloud (Terraform 1.10 ou mais novo):

```bash
cd environments/dev
terraform init -backend=false
terraform validate
terraform test
```

Para aplicar, configure as credenciais da AWS, crie o bucket S3 do estado e ajuste `backend.tf.json`. O NAT Gateway e o EKS geram custo enquanto existirem.

```bash
terraform init
terraform plan -out=tfplan
terraform apply tfplan
```

## Status

| Etapa | Situação |
|---|---|
| Código do ambiente `dev` | Implementado |
| `validate` e `test` com provider simulado | Validado |
| `plan` e `apply` em uma conta AWS | Ainda não executado |

O `terraform fmt` não confere arquivos `.tf.json`. Aqui, o lint cobre só o arquivo de teste, e o `validate` confere a configuração.

## Repositórios relacionados

- [terraform-aws-modules](https://github.com/samela-pessoa/terraform-aws-modules): módulos usados aqui.
- [infrastructure-terraform-ci-cd](https://github.com/samela-pessoa/infrastructure-terraform-ci-cd): pipeline de criação e destruição. O workflow deste repositório usa o mesmo script para lint, validate e testes.
