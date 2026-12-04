# Carga de demonstração

O arquivo `scripts/demo-seed.sql` cria uma loja isolada chamada **DEMO - Loja Ferragens (dados fictícios)** com:

- 8 fornecedores fictícios, com representantes, WhatsApp, endereços, marcas e condições comerciais.
- 30 produtos de ferragens, elétrica, hidráulica, fixação e pintura, com custo, preço e saldo variados.
- 30 cotações vinculando os produtos aos fornecedores, com duas faixas de desconto por quantidade.
- Saldos iniciais, estoques mínimos e movimentações iniciais rastreáveis.

## Segurança

**Não execute este script na base de produção.** A tabela `product` é compartilhada entre lojas no modelo atual; por isso, os produtos de demonstração também seriam visíveis no catálogo global da mesma base.

A execução exige liberação explícita na mesma sessão PostgreSQL:

```sql
SET app.demo_seed_enabled = 'yes';
```

Depois execute o arquivo completo em uma base local ou de homologação isolada, já migrada até V17. O script é transacional e idempotente para os códigos `DEMO-*`. Ele cria um usuário técnico desabilitado, sem credencial de login, e não cria vendas fictícias nem altera os saldos da loja principal.

Ao final, a consulta de conferência deve retornar 8 fornecedores, 30 produtos, 30 cotações e 30 saldos de demonstração.
