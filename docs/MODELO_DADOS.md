# Modelo de dados

| Migração | Entidades / garantias |
| --- | --- |
| V1 | Loja, usuário, papéis, categorias, unidades e produtos; dinheiro NUMERIC(14,2), identificadores UUID |
| V2 | Precisão/incremento por unidade, local, saldo por produto/local e razão imutável de movimentos |
| V3 | Configuração, contatos cliente/fornecedor, comandos idempotentes, auditoria, caixa/entradas, venda/itens, reservas, compras/itens/recebimentos, contas/pagamentos, tokens, preferências e outbox |
| V4 | Devolução integral de recebimento ao fornecedor, referência aos movimentos compensatórios e preservação do documento original |
| V5 | Dinheiro entregue e troco calculado na venda; somente o pagamento líquido movimenta a gaveta |
| V6 | Fotos privadas de produtos, vinculadas ao cadastro |
| V7 | Eventos internos de erro e diagnóstico |
| V8 | Tratamento de produtos sem categoria |
| V9 | Marca de produto |
| V10 | Sessões de autenticação persistidas em JDBC |
| V11 | Correção do search_path da função de proteção do histórico |
| V12 | Identificação e leitura por código de barras de prateleira |
| V13 | Custo de aquisição efetivo por item recebido e livro de eventos do custo médio ponderado |
| V14 | Proteção contra alteração ou exclusão do histórico de eventos de custo |
| V15 | Perfil comercial complementar dos fornecedores: representante, WhatsApp, cidade, portfólio, marcas, pedido mínimo, descontos, pagamento, entrega, frete, troca e garantia |
| V16 | Cotações estruturadas por fornecedor/produto, faixas de preço por volume e frete no pedido/recebimento |

## Relações comerciais

Uma `party` representa CUSTOMER ou SUPPLIER. Fornecedores também guardam representante, WhatsApp, cidade, produtos, marcas, pedido mínimo, descontos, pagamento, prazo, frete, troca e garantia. Esses campos comerciais são descritivos (texto livre); ainda não representam uma tabela normalizada de ofertas/preços por produto, marca e faixa de quantidade. Cliente online tem `user_id` único; compras de balcão identificadas usam explicitamente esse cadastro. O sistema não associa compras por semelhança de nome/telefone.

`sale` guarda canal, status, cliente, subtotal/desconto/entrega/total, datas e snapshots em `sale_item`. Itens podem apontar para seu movimento físico. Pedido online tem `inventory_reservation` por item e prazo em `sale.expires_at`. Orçamento não cria reserva ou financeiro.

`purchase_order` e `purchase_item` guardam o pedido ao fornecedor. Cada `purchase_receipt` registra material recebido e tem linhas com movimentos de entrada. `purchase_return` compensa integralmente um recebimento, sem apagar o original.

`financial_account` guarda obrigação, vencimento, origem e valor pago. `financial_payment` registra pagamentos/recebimentos e compensações ligadas ao original. Cada venda tem um título; cada recebimento de compra tem outro. Dinheiro aponta para `cash_entry`; Pix/cartão/transferência não movimentam a gaveta.

`cash_session` tem abertura e conferência de fechamento. Um índice parcial permite uma única sessão aberta por loja. Entradas da gaveta são imutáveis; a posição é abertura + somatório de entradas/saídas.

## Estoque e precisão

Quantidades usam NUMERIC(19,4), validadas por unidade: UN inteiro; M passo 0.01; KG/L passo 0.001. Novas unidades têm precisão/incremento explícitos. Físico, reservado e indisponível nunca são negativos; reservado + indisponível não pode superar o físico. A chave de saldo é produto/local.

Movimentos têm snapshots de código/nome/unidade, quantidade, delta, valores anteriores/posteriores, motivo, ator, instante e chave idempotente. Índices únicos restringem abertura inicial e estorno. Trigger rejeita UPDATE/DELETE. A reserva é consumida/liberada por transição do pedido e seus eventos de auditoria.

Dinheiro é NUMERIC(14,2)/BigDecimal e trafega como string decimal. Totais de linhas usam HALF_UP para duas casas; recebimentos fracionados de compras usam diferença de totais acumulados para manter os centavos do pedido.

## Acesso, histórico e e-mail

`auth_revision` invalida sessões anteriores após mudança de acesso/senha. E-mail é único sem distinguir maiúsculas/minúsculas; o endereço precisa ser verificado para os fluxos que o exigem.

`account_token` contém somente hash do segredo e propósito/validade/uso. `notification_outbox` guarda destinatário, evento, mensagem, tentativas, lease e resultado; chave única usuário/evento. `notification_preference` configura os alertas por usuário. `audit_event` registra ator, entidade, motivo e instante sem senhas ou tokens.

O catálogo/local/caixa desta versão atendem uma loja principal; não há promessa de isolamento de catálogo multiloja. Não existem tabelas simuladas de tributos, gateway bancário ou emissão fiscal.


### Cotações estruturadas de fornecedores

- `supplier_offer`: vincula fornecedor, produto, marca/código do fornecedor, preço unitário base, quantidade mínima, frete, prazo, data/validade, observações e estado ativo.
- `supplier_offer_tier`: registra faixas de quantidade e preço unitário por cotação. A faixa aplicável é a maior quantidade mínima que não ultrapassa a quantidade comparada.
- As cotações são isoladas por loja e mantidas no histórico por desativação lógica. A comparação exclui ofertas inativas, vencidas, fornecedores inativos e quantidades abaixo do pedido mínimo.


O campo `purchase_order.freight_cost` armazena o frete total do pedido. `purchase_receipt.freight_cost` registra a parcela reconhecida em cada recebimento; o rateio acompanha o valor acumulado de mercadoria recebida e é reconciliado quando uma remessa é devolvida.

As revisões de uma cotação desativam a versão anterior e criam um novo registro, mantendo os preços e as faixas antigas para auditoria e comparação histórica.

O frete de cada recebimento é distribuído proporcionalmente pelo valor dos itens e incorporado ao `landed_unit_cost` em `purchase_receipt_item`. O serviço `ProductCostingService` atualiza `product.cost` pelo método de custo médio ponderado móvel e grava cada alteração em `product_cost_event`, vinculada à movimentação física. Na confirmação, `sale_item.unit_cost` recebe o custo vigente, tornando o custo da venda histórico e imutável frente a compras futuras. Devoluções de vendas recompõem o estoque ao custo histórico da venda; devoluções a fornecedores retiram estoque pelo custo médio vigente. Eventos de custo não são apagados nem atualizados. Esse custeio é gerencial, não fiscal, e não inclui tributos ou despesas indiretas que não estejam modelados. Na implantação, o custo já cadastrado de cada produto é a base inicial; o sistema não recalcula retroativamente o custo médio de todo o estoque nem reescreve custos de vendas anteriores à V13.


| V17 | Endereço estruturado para fornecedor/cliente (rua, número, bairro, CEP e UF), índices para filtro por cidade e marca; mantém o campo legado de endereço para compatibilidade. |
