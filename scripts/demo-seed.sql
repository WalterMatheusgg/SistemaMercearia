-- Dados fictícios para ambiente LOCAL / HOMOLOGAÇÃO isolado.
-- ATENÇÃO: product é uma tabela compartilhada entre lojas. NÃO executar na base de produção.
-- Para liberar explicitamente nesta sessão, execute antes: SET app.demo_seed_enabled = 'yes';
-- O script cria uma loja DEMO separada e um usuário técnico desabilitado (sem login).
BEGIN;

DO $guard$
BEGIN
  IF current_setting('app.demo_seed_enabled', true) IS DISTINCT FROM 'yes' THEN
    RAISE EXCEPTION 'Carga bloqueada. Em uma base LOCAL/HOMOLOGAÇÃO isolada, libere explicitamente com SET app.demo_seed_enabled = ''yes'';';
  END IF;
END
$guard$;

INSERT INTO store(id,name)
VALUES ('00000000-0000-0000-0000-000000000099','DEMO - Loja Ferragens (dados fictícios)')
ON CONFLICT (id) DO UPDATE SET name=EXCLUDED.name;
INSERT INTO store_settings(store_id)
VALUES ('00000000-0000-0000-0000-000000000099')
ON CONFLICT (store_id) DO NOTHING;
INSERT INTO app_user(id,store_id,username,password_hash,enabled,email,email_verified)
VALUES ('00000000-0000-0000-0000-000000000398','00000000-0000-0000-0000-000000000099',
        'demo-seed-disabled','NOT-A-LOGIN-CREDENTIAL',false,'demo-seed@invalid.local',false)
ON CONFLICT (id) DO NOTHING;
INSERT INTO inventory_location(id,store_id,name,active)
VALUES ('00000000-0000-0000-0000-000000000299','00000000-0000-0000-0000-000000000099',
        'Estoque principal DEMO',true)
ON CONFLICT (id) DO NOTHING;
INSERT INTO category(id,name,active) VALUES
 ('00000000-0000-0000-0000-000000000105','Pintura e acabamento',true),
 ('00000000-0000-0000-0000-000000000106','Vedação e adesivos',true)
ON CONFLICT (name) DO NOTHING;

INSERT INTO party(
 id,store_id,kind,name,email,phone,document,address,address_street,address_number,
 address_district,postal_code,state,active,representative_name,whatsapp,city,products,
 brands,minimum_order,quantity_discount,payment_terms,delivery_time,freight_terms,
 return_policy,warranty_policy
) VALUES
 ('00000000-0000-0000-0000-000000000301','00000000-0000-0000-0000-000000000099','SUPPLIER','Centro-Oeste Ferragens Atacadista Ltda.','vendas@demo-centrooeste.invalid','(61) 3333-0101','00.000.001/0001-01','Brasília - DF','SIA Trecho 3','Lote 120','Zona Industrial','71200-030','DF',true,'Marcos Oliveira','(61) 99999-0101','Brasília','Ferramentas manuais','Tramontina, Vonder','R$ 500,00','10 un.: 3% | 50 un.: 7%','Pix, boleto 28 dias','2 dias úteis','Grátis acima de R$ 1.500,00','Troca em até 7 dias com nota fiscal','Garantia conforme fabricante'),
 ('00000000-0000-0000-0000-000000000302','00000000-0000-0000-0000-000000000099','SUPPLIER','Distribuidora Goiás de Ferramentas Ltda.','comercial@demo-goias.invalid','(62) 3333-0202','00.000.002/0001-02','Goiânia - GO','Av. Perimetral Norte','2500','Setor Cândida de Morais','74463-300','GO',true,'Juliana Martins','(62) 99999-0202','Goiânia','Ferramentas elétricas e acessórios','Bosch, Vonder','R$ 800,00','5 un.: 4% | 20 un.: 8%','Pix, boleto 30/60 dias','3 dias úteis','Frete por conta do comprador','Troca em até 7 dias','Garantia de fábrica'),
 ('00000000-0000-0000-0000-000000000303','00000000-0000-0000-0000-000000000099','SUPPLIER','Elétrica Brasil Distribuição Ltda.','vendas@demo-eletrica.invalid','(11) 3333-0303','00.000.003/0001-03','São Paulo - SP','Rua do Gasômetro','880','Brás','03004-000','SP',true,'Rafael Costa','(11) 99999-0303','São Paulo','Materiais elétricos','WEG, Tramontina, Avant','R$ 600,00','20 un.: 3% | 100 un.: 6%','Pix, boleto 30 dias','4 dias úteis','R$ 35,00 por pedido','Troca em até 7 dias','Garantia conforme fabricante'),
 ('00000000-0000-0000-0000-000000000304','00000000-0000-0000-0000-000000000099','SUPPLIER','Atacado Instalações Elétricas Ltda.','pedidos@demo-atacadoeletrico.invalid','(31) 3333-0404','00.000.004/0001-04','Belo Horizonte - MG','Av. Amazonas','4100','Gameleira','30510-000','MG',true,'Patrícia Souza','(31) 99999-0404','Belo Horizonte','Disjuntores, tomadas e cabos','Steck, WEG, Sil','R$ 450,00','10 un.: 4% | 50 un.: 8%','Pix, cartão, boleto 30 dias','3 dias úteis','Grátis acima de R$ 900,00','Troca em até 7 dias','Garantia de fábrica'),
 ('00000000-0000-0000-0000-000000000305','00000000-0000-0000-0000-000000000099','SUPPLIER','Hidráulica Nacional Comercial Ltda.','comercial@demo-hidraulica.invalid','(34) 3333-0505','00.000.005/0001-05','Uberlândia - MG','Av. João Naves de Ávila','6000','Santa Mônica','38408-288','MG',true,'André Ribeiro','(34) 99999-0505','Uberlândia','Torneiras, tubos e conexões','Tigre, Amanco, Herc','R$ 700,00','20 un.: 3% | 80 un.: 7%','Pix, boleto 30/60 dias','5 dias úteis','R$ 40,00 por pedido','Troca mediante análise','Garantia conforme fabricante'),
 ('00000000-0000-0000-0000-000000000306','00000000-0000-0000-0000-000000000099','SUPPLIER','Casa das Conexões e Vedação Ltda.','vendas@demo-conexoes.invalid','(41) 3333-0606','00.000.006/0001-06','Curitiba - PR','Rua João Bettega','3200','Portão','81070-001','PR',true,'Camila Ferreira','(41) 99999-0606','Curitiba','Conexões, sifões e vedantes','Amanco, Tigre, VedaTudo','R$ 350,00','10 un.: 3% | 40 un.: 6%','Pix, boleto 30 dias','4 dias úteis','Grátis acima de R$ 1.200,00','Troca em até 7 dias','Garantia conforme fabricante'),
 ('00000000-0000-0000-0000-000000000307','00000000-0000-0000-0000-000000000099','SUPPLIER','Fixadores do Brasil Atacadista Ltda.','pedidos@demo-fixadores.invalid','(19) 3333-0707','00.000.007/0001-07','Campinas - SP','Rod. Anhanguera','KM 104','Jardim Garcia','13061-155','SP',true,'Felipe Almeida','(19) 99999-0707','Campinas','Parafusos, buchas e pregos','Ciser, Jomarca, Ancora','R$ 300,00','1 kg.: 4% | 10 kg.: 9%','Pix, boleto 28 dias','2 dias úteis','R$ 25,00 por pedido','Troca em até 7 dias','Garantia contra defeito de fabricação'),
 ('00000000-0000-0000-0000-000000000308','00000000-0000-0000-0000-000000000099','SUPPLIER','Tintas e Acabamentos Centro-Sul Ltda.','vendas@demo-tintas.invalid','(62) 3333-0808','00.000.008/0001-08','Anápolis - GO','Av. Brasil Norte','1500','Cidade Jardim','75080-240','GO',true,'Beatriz Nunes','(62) 99999-0808','Anápolis','Tintas e acessórios de pintura','Suvinil, Coral, Atlas','R$ 900,00','5 un.: 3% | 20 un.: 7%','Pix, boleto 30/60/90 dias','3 dias úteis','Grátis acima de R$ 1.800,00','Latas fechadas e sem violação','Garantia conforme fabricante')
ON CONFLICT (id) DO UPDATE SET
 name=EXCLUDED.name,email=EXCLUDED.email,phone=EXCLUDED.phone,document=EXCLUDED.document,
 address=EXCLUDED.address,address_street=EXCLUDED.address_street,address_number=EXCLUDED.address_number,
 address_district=EXCLUDED.address_district,postal_code=EXCLUDED.postal_code,state=EXCLUDED.state,
 active=EXCLUDED.active,representative_name=EXCLUDED.representative_name,whatsapp=EXCLUDED.whatsapp,
 city=EXCLUDED.city,products=EXCLUDED.products,brands=EXCLUDED.brands,minimum_order=EXCLUDED.minimum_order,
 quantity_discount=EXCLUDED.quantity_discount,payment_terms=EXCLUDED.payment_terms,
 delivery_time=EXCLUDED.delivery_time,freight_terms=EXCLUDED.freight_terms,
 return_policy=EXCLUDED.return_policy,warranty_policy=EXCLUDED.warranty_policy,updated_at=now();

CREATE TEMP TABLE demo_product_seed(
 code VARCHAR(40) PRIMARY KEY,name VARCHAR(160),description VARCHAR(2000),category_name VARCHAR(100),
 unit_code VARCHAR(12),brand VARCHAR(80),cost NUMERIC(14,2),price NUMERIC(14,2),
 stock NUMERIC(19,4),minimum_quantity NUMERIC(19,4),supplier_id UUID,delivery_days INTEGER,freight_cost NUMERIC(14,2)
) ON COMMIT DROP;
INSERT INTO demo_product_seed VALUES
 ('DEMO-FER-001','Martelo unha 25 mm','Martelo de aço com cabo emborrachado para uso geral.','Ferramentas manuais','UN','Tramontina',28.50,44.90,22,5,'00000000-0000-0000-0000-000000000301',2,18),
 ('DEMO-FER-002','Alicate universal 8 polegadas','Alicate universal isolado para manutenção e instalações.','Ferramentas manuais','UN','Vonder',32.00,54.90,16,4,'00000000-0000-0000-0000-000000000301',2,18),
 ('DEMO-FER-003','Chave de fenda 1/4 x 6','Chave de fenda com haste em aço e cabo anatômico.','Ferramentas manuais','UN','Tramontina',8.50,14.90,45,8,'00000000-0000-0000-0000-000000000301',2,18),
 ('DEMO-FER-004','Chave Phillips 1/4 x 6','Chave Phillips para montagem e manutenção.','Ferramentas manuais','UN','Tramontina',9.20,15.90,40,8,'00000000-0000-0000-0000-000000000301',2,18),
 ('DEMO-FER-005','Trena 5 metros','Trena com trava e fita graduada de 5 metros.','Ferramentas manuais','UN','Vonder',18.00,29.90,25,6,'00000000-0000-0000-0000-000000000302',3,22),
 ('DEMO-FER-006','Arco de serra 12 polegadas','Arco ajustável para lâminas de 12 polegadas.','Ferramentas manuais','UN','Vonder',26.00,42.90,9,3,'00000000-0000-0000-0000-000000000302',3,22),
 ('DEMO-FER-007','Jogo de brocas aço rápido 13 peças','Jogo de brocas para metais em estojo organizador.','Ferramentas manuais','UN','Bosch',45.00,74.90,7,3,'00000000-0000-0000-0000-000000000302',3,22),
 ('DEMO-FER-008','Disco de corte 4,5 polegadas','Disco abrasivo para corte de metais.','Ferramentas manuais','UN','Vonder',4.50,8.90,60,12,'00000000-0000-0000-0000-000000000302',3,22),
 ('DEMO-ELE-009','Furadeira de impacto 650 W','Furadeira de impacto com mandril de 1/2 polegada.','Elétrica','UN','Bosch',220.00,329.00,8,2,'00000000-0000-0000-0000-000000000303',4,35),
 ('DEMO-ELE-010','Esmerilhadeira 4,5 polegadas 750 W','Esmerilhadeira angular para corte e desbaste.','Elétrica','UN','Vonder',180.00,289.00,5,2,'00000000-0000-0000-0000-000000000303',4,35),
 ('DEMO-ELE-011','Fita isolante 18 mm x 10 m','Fita isolante antichama para instalações elétricas.','Elétrica','UN','3M',4.50,8.50,100,20,'00000000-0000-0000-0000-000000000303',4,35),
 ('DEMO-ELE-012','Cabo flexível 2,5 mm²','Cabo flexível para instalações elétricas internas.','Elétrica','M','Sil',2.30,4.20,150,50,'00000000-0000-0000-0000-000000000303',4,35),
 ('DEMO-ELE-013','Disjuntor bipolar 32 A','Disjuntor termomagnético bipolar curva C.','Elétrica','UN','Steck',32.00,54.90,12,4,'00000000-0000-0000-0000-000000000304',3,28),
 ('DEMO-ELE-014','Tomada 10 A branca','Tomada padrão brasileiro 10 A para embutir.','Elétrica','UN','Tramontina',7.80,14.90,35,10,'00000000-0000-0000-0000-000000000304',3,28),
 ('DEMO-ELE-015','Lâmpada LED 12 W','Lâmpada LED bivolt de luz branca.','Elétrica','UN','Avant',6.50,12.90,50,15,'00000000-0000-0000-0000-000000000304',3,28),
 ('DEMO-ELE-016','Extensão elétrica 5 m','Extensão elétrica com cabo de 5 metros e três tomadas.','Elétrica','UN','Force Line',32.00,54.90,6,2,'00000000-0000-0000-0000-000000000304',3,28),
 ('DEMO-HID-017','Torneira de cozinha de parede','Torneira metálica de parede para cozinha.','Hidráulica','UN','Herc',62.00,99.00,9,3,'00000000-0000-0000-0000-000000000305',5,32),
 ('DEMO-HID-018','Registro esfera 1/2 polegada','Registro de esfera em metal para água.','Hidráulica','UN','Tigre',21.00,36.00,17,4,'00000000-0000-0000-0000-000000000305',5,32),
 ('DEMO-HID-019','Tubo PVC soldável 25 mm','Tubo PVC soldável para água fria.','Hidráulica','M','Amanco',8.50,14.50,90,20,'00000000-0000-0000-0000-000000000305',5,32),
 ('DEMO-HID-020','Joelho PVC soldável 25 mm','Joelho 90 graus para tubulação soldável.','Hidráulica','UN','Tigre',1.40,2.90,120,30,'00000000-0000-0000-0000-000000000305',5,32),
 ('DEMO-HID-021','Sifão sanfonado universal','Sifão sanfonado para lavatórios e pias.','Hidráulica','UN','Herc',8.50,15.90,18,5,'00000000-0000-0000-0000-000000000306',4,24),
 ('DEMO-HID-022','Fita veda rosca 18 mm x 10 m','Fita de PTFE para vedação de conexões roscadas.','Vedação e adesivos','UN','VedaTudo',2.10,4.50,75,15,'00000000-0000-0000-0000-000000000306',4,24),
 ('DEMO-FIX-023','Parafuso sextavado 1/4 x 2','Parafuso sextavado zincado para fixação.','Fixação','UN','Ciser',0.75,1.50,300,100,'00000000-0000-0000-0000-000000000307',2,20),
 ('DEMO-FIX-024','Bucha nylon 8 mm','Bucha de nylon para fixações em alvenaria.','Fixação','UN','Ancora',0.18,0.45,500,150,'00000000-0000-0000-0000-000000000307',2,20),
 ('DEMO-FIX-025','Prego 18 x 27','Prego de aço para construção civil.','Fixação','KG','Gerdau',17.00,28.00,34,10,'00000000-0000-0000-0000-000000000307',2,20),
 ('DEMO-FIX-026','Arruela lisa 1/4','Arruela lisa zincada para parafusos.','Fixação','UN','Ciser',0.12,0.30,250,80,'00000000-0000-0000-0000-000000000307',2,20),
 ('DEMO-FIX-027','Parafuso chipboard 4,5 x 50','Parafuso para madeira e montagem de móveis.','Fixação','UN','Jomarca',0.22,0.55,200,50,'00000000-0000-0000-0000-000000000307',2,20),
 ('DEMO-PIN-028','Tinta acrílica fosca 18 L','Tinta acrílica para paredes internas e externas.','Pintura e acabamento','UN','Suvinil',198.00,279.00,4,2,'00000000-0000-0000-0000-000000000308',3,45),
 ('DEMO-PIN-029','Pincel para pintura 2 polegadas','Pincel com cerdas para tintas à base de água.','Pintura e acabamento','UN','Atlas',8.00,15.90,22,6,'00000000-0000-0000-0000-000000000308',3,45),
 ('DEMO-PIN-030','Rolo de lã 23 cm','Rolo de lã sintética para pintura de paredes.','Pintura e acabamento','UN','Atlas',16.00,29.90,13,4,'00000000-0000-0000-0000-000000000308',3,45);

INSERT INTO product(id,code,name,description,category_id,base_unit_code,cost,price,brand,active)
SELECT md5('demo-product:'||s.code)::uuid,s.code,s.name,s.description,c.id,s.unit_code,
       s.cost,s.price,s.brand,true
FROM demo_product_seed s JOIN category c ON c.name=s.category_name
ON CONFLICT (code) DO UPDATE SET
 name=EXCLUDED.name,description=EXCLUDED.description,category_id=EXCLUDED.category_id,
 base_unit_code=EXCLUDED.base_unit_code,cost=EXCLUDED.cost,price=EXCLUDED.price,
 brand=EXCLUDED.brand,active=true,updated_at=now();

INSERT INTO inventory_balance(location_id,product_id,physical,reserved,unavailable,minimum_quantity)
SELECT '00000000-0000-0000-0000-000000000299',p.id,s.stock,0,0,s.minimum_quantity
FROM demo_product_seed s JOIN product p ON p.code=s.code
ON CONFLICT (location_id,product_id) DO NOTHING;

INSERT INTO inventory_movement(
 id,store_id,location_id,product_id,kind,product_code,product_name,unit_code,quantity,delta,
 balance_before,balance_after,minimum_before,minimum_after,reason,actor_id,actor_name,
 idempotency_key,request_fingerprint
)
SELECT md5('demo-initial:'||s.code)::uuid,
       '00000000-0000-0000-0000-000000000099',
       '00000000-0000-0000-0000-000000000299',p.id,'INITIAL',p.code,p.name,p.base_unit_code,
       s.stock,s.stock,0,s.stock,0,s.minimum_quantity,'Carga inicial de demonstração',
       '00000000-0000-0000-0000-000000000398','Carga de demonstração',
       md5('demo-idempotency:'||s.code)::uuid,md5('demo-fingerprint:'||s.code)
FROM demo_product_seed s JOIN product p ON p.code=s.code
WHERE NOT EXISTS (
 SELECT 1 FROM inventory_movement m
 WHERE m.location_id='00000000-0000-0000-0000-000000000299'
   AND m.product_id=p.id AND m.kind='INITIAL'
)
ON CONFLICT (store_id,idempotency_key) DO NOTHING;

INSERT INTO supplier_offer(
 id,store_id,supplier_id,product_id,brand,supplier_product_code,unit_cost,
 minimum_order_quantity,quoted_at,valid_until,delivery_days,freight_cost,notes,active,created_by
)
SELECT md5('demo-offer:'||s.code)::uuid,'00000000-0000-0000-0000-000000000099',
       s.supplier_id,p.id,s.brand,s.code,s.cost,1,CURRENT_DATE,CURRENT_DATE+90,
       s.delivery_days,s.freight_cost,'Cotação fictícia para demonstração do ERP.',true,
       '00000000-0000-0000-0000-000000000398'
FROM demo_product_seed s JOIN product p ON p.code=s.code
ON CONFLICT (id) DO UPDATE SET
 supplier_id=EXCLUDED.supplier_id,product_id=EXCLUDED.product_id,brand=EXCLUDED.brand,
 supplier_product_code=EXCLUDED.supplier_product_code,unit_cost=EXCLUDED.unit_cost,
 minimum_order_quantity=EXCLUDED.minimum_order_quantity,quoted_at=EXCLUDED.quoted_at,
 valid_until=EXCLUDED.valid_until,delivery_days=EXCLUDED.delivery_days,
 freight_cost=EXCLUDED.freight_cost,notes=EXCLUDED.notes,active=true,updated_at=now();

INSERT INTO supplier_offer_tier(id,offer_id,minimum_quantity,unit_cost)
SELECT md5('demo-tier-10:'||s.code)::uuid,md5('demo-offer:'||s.code)::uuid,10,round(s.cost*0.97,2)
FROM demo_product_seed s
ON CONFLICT (offer_id,minimum_quantity) DO UPDATE SET unit_cost=EXCLUDED.unit_cost;
INSERT INTO supplier_offer_tier(id,offer_id,minimum_quantity,unit_cost)
SELECT md5('demo-tier-50:'||s.code)::uuid,md5('demo-offer:'||s.code)::uuid,50,round(s.cost*0.93,2)
FROM demo_product_seed s
ON CONFLICT (offer_id,minimum_quantity) DO UPDATE SET unit_cost=EXCLUDED.unit_cost;

COMMIT;

SELECT
 (SELECT count(*) FROM party WHERE store_id='00000000-0000-0000-0000-000000000099' AND kind='SUPPLIER') AS fornecedores_demo,
 (SELECT count(*) FROM product WHERE code LIKE 'DEMO-%') AS produtos_demo,
 (SELECT count(*) FROM supplier_offer WHERE store_id='00000000-0000-0000-0000-000000000099') AS cotacoes_demo,
 (SELECT count(*) FROM inventory_balance b JOIN inventory_location l ON l.id=b.location_id WHERE l.store_id='00000000-0000-0000-0000-000000000099') AS saldos_demo;
