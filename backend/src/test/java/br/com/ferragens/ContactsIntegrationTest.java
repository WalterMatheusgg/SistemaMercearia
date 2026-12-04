package br.com.ferragens;

import static org.assertj.core.api.Assertions.*;

import br.com.ferragens.auth.CurrentActorService.Actor;
import br.com.ferragens.commerce.ContactsService;
import br.com.ferragens.commerce.Db;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;

import java.util.*;

@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@ActiveProfiles("test")
class ContactsIntegrationTest {
    private static final String SCHEMA = "contacts_" + UUID.randomUUID().toString().replace("-", "");

    @DynamicPropertySource
    static void properties(DynamicPropertyRegistry properties) {
        IntegrationServices.configure(properties, SCHEMA);
    }

    @Autowired Db db;
    @Autowired ContactsService contacts;
    Actor actor;

    @BeforeEach
    void fixture() {
        UUID user = UUID.randomUUID();
        String username = "owner-" + user;
        db.jdbc.update(
                "INSERT INTO app_user(id,store_id,username,password_hash,email,email_verified)"
                        + " VALUES(?,?,?,?,?,true)",
                user, Db.STORE, username, "unused", user + "@ferragens.local");
        db.jdbc.update("INSERT INTO user_role(user_id,role_code) VALUES(?,'ROLE_OWNER')", user);
        actor = new Actor(user, Db.STORE, username);
    }

    @Test
    void supplierProfileShowsLinkedProductsPriceTiersAndPurchaseHistory() {
        var supplierProfile = contacts.save(actor, UUID.randomUUID(), "SUPPLIER", null,
                new ContactsService.Contact(
                        "Fornecedor com catálogo", null, null, null, null,
                        "Rua das Ferragens", "10", "Centro", "70000-000", "DF", true,
                        "Representante", "(61) 99999-0000", "Brasília",
                        "Ferramentas", "", "R$ 300,00", null, "Pix",
                        "2 dias", "Frete R$ 20,00", "Troca em 7 dias", "Garantia do fabricante"));
        UUID supplierId = UUID.fromString(supplierProfile.get("id").toString());
        UUID productId = UUID.randomUUID();
        db.jdbc.update(
                "INSERT INTO product(id,code,name,description,category_id,base_unit_code,cost,price,brand) "
                        + "VALUES(?,?,?,?,?,'UN',10,18,'Vonder')",
                productId, "LINK-" + productId.toString().substring(0, 12),
                "Alicate universal 8 polegadas", "Alicate de uso geral",
                UUID.fromString("00000000-0000-0000-0000-000000000101"));
        UUID offerId = UUID.randomUUID();
        db.jdbc.update(
                "INSERT INTO supplier_offer(id,store_id,supplier_id,product_id,brand,unit_cost,"
                        + "minimum_order_quantity,quoted_at,freight_cost,active,created_by) "
                        + "VALUES(?,?,?,?,?,8,1,CURRENT_DATE,15,true,?)",
                offerId, Db.STORE, supplierId, productId, "Vonder", actor.userId());
        db.jdbc.update(
                "INSERT INTO supplier_offer_tier(id,offer_id,minimum_quantity,unit_cost) VALUES(?,?,10,7.50)",
                UUID.randomUUID(), offerId);
        db.jdbc.update(
                "INSERT INTO purchase_order(id,store_id,supplier_id,supplier_name,status,total,due_date,note,created_by,freight_cost) "
                        + "VALUES(?,?,?,'Fornecedor com catálogo','OPEN',80,CURRENT_DATE,'Pedido de teste',?,15)",
                UUID.randomUUID(), Db.STORE, supplierId, actor.userId());

        var listed = contacts.list(actor, "SUPPLIER", "Fornecedor com catálogo", "", "Vonder", 0, 20);
        var listedSupplier = (Map<?, ?>) ((List<?>) listed.get("content")).get(0);
        assertThat(listedSupplier.get("products").toString()).contains("Alicate universal 8 polegadas");

        var detail = contacts.detail(actor, supplierId, "SUPPLIER");
        var offers = (List<?>) detail.get("supplierOffers");
        assertThat(offers).hasSize(1);
        var offer = (Map<?, ?>) offers.get(0);
        assertThat(offer.get("productName")).isEqualTo("Alicate universal 8 polegadas");
        assertThat((List<?>) offer.get("tiers")).hasSize(1);
        assertThat((List<?>) detail.get("purchaseOrders")).hasSize(1);
    }

    @Test
    void supplierProfileSupportsStructuredAddressFiltersAndSafeDeactivation() {
        var saved = contacts.save(actor, UUID.randomUUID(), "SUPPLIER", null,
                new ContactsService.Contact(
                        "Fornecedor Estruturado", null, "(61) 3333-4444", null, null,
                        "Avenida Central", "123", "Asa Norte", "70000-000", "DF", true,
                        "Representante Comercial", "(61) 99999-8888", "Brasília",
                        "Parafusos e ferramentas", "Tramontina, Vonder", "R$ 500,00",
                        "1-9: R$ 10,00; 10+: R$ 8,50", "Pix ou boleto 30 dias",
                        "3 dias úteis", "Grátis acima de R$ 1.000,00",
                        "Troca em até 7 dias", "Garantia conforme fabricante"));
        UUID id = UUID.fromString(saved.get("id").toString());

        assertThat(saved.get("addressStreet")).isEqualTo("Avenida Central");
        assertThat(saved.get("addressNumber")).isEqualTo("123");
        assertThat(saved.get("state").toString().trim()).isEqualTo("DF");
        assertThat(saved.get("representativeName")).isEqualTo("Representante Comercial");
        assertThat(saved.get("whatsapp")).isEqualTo("(61) 99999-8888");
        assertThat(saved.get("brands")).isEqualTo("Tramontina, Vonder");
        assertThat(saved.get("minimumOrder")).isEqualTo("R$ 500,00");
        assertThat((String) saved.get("quantityDiscount")).contains("10+: R$ 8,50");
        assertThat(saved.get("paymentTerms")).isEqualTo("Pix ou boleto 30 dias");
        assertThat(saved.get("deliveryTime")).isEqualTo("3 dias úteis");
        assertThat((String) saved.get("freightTerms")).contains("Grátis");
        assertThat((String) saved.get("returnPolicy")).contains("7 dias");
        assertThat((String) saved.get("warrantyPolicy")).contains("fabricante");

        var filtered = contacts.list(actor, "SUPPLIER", "Fornecedor", "Brasília", "Vonder", 0, 20);
        assertThat((List<?>) filtered.get("content")).hasSize(1);

        contacts.deactivate(actor, UUID.randomUUID(), id, "SUPPLIER");
        assertThat(contacts.detail(actor, id, "SUPPLIER").get("active")).isEqualTo(false);
        var inactiveSupplier = contacts.list(actor, "SUPPLIER", "Fornecedor", "Brasília", "Vonder", 0, 20);
        assertThat((List<?>) inactiveSupplier.get("content")).hasSize(1);
        assertThat(((Map<?, ?>) ((List<?>) inactiveSupplier.get("content")).get(0)).get("active"))
                .isEqualTo(false);
    }
}
