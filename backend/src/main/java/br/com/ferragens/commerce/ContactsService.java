package br.com.ferragens.commerce;

import br.com.ferragens.auth.CurrentActorService.Actor;
import br.com.ferragens.shared.BusinessRuleException;

import jakarta.validation.constraints.*;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.*;

@Service
@Transactional
public class ContactsService {
    private final Db db;
    private final CommandGate gate;

    public ContactsService(Db db, CommandGate gate) {
        this.db = db;
        this.gate = gate;
    }

    public record Contact(
            @Size(max = 160) String name,
            @Email @Size(max = 254) String email,
            @Size(max = 40) String phone,
            @Size(max = 30) String document,
            @Size(max = 500) String address,
            @Size(max = 160) String addressStreet,
            @Size(max = 30) String addressNumber,
            @Size(max = 120) String addressDistrict,
            @Size(max = 12) String postalCode,
            @Size(max = 2) String state,
            boolean active,
            @Size(max = 160) String representativeName,
            @Size(max = 40) String whatsapp,
            @Size(max = 120) String city,
            @Size(max = 1000) String products,
            @Size(max = 1000) String brands,
            @Size(max = 200) String minimumOrder,
            @Size(max = 500) String quantityDiscount,
            @Size(max = 500) String paymentTerms,
            @Size(max = 160) String deliveryTime,
            @Size(max = 300) String freightTerms,
            @Size(max = 1000) String returnPolicy,
            @Size(max = 1000) String warrantyPolicy) {}

    static String kind(String kind) {
        if (!Set.of("CUSTOMER", "SUPPLIER").contains(kind))
            throw new BusinessRuleException("Tipo de cadastro inválido.");
        return kind;
    }

    @Transactional(readOnly = true)
    public Map<String, Object> list(Actor actor, String kind, String query, String city, String brand, int page, int size) {
        kind(kind);
        String pattern = likePattern(query);
        String cityPattern = likePattern(city);
        String brandPattern = likePattern(brand);
        String from = " FROM party WHERE store_id=? AND kind=? AND lower(name) LIKE ? ESCAPE '\\'"
                + " AND (?='' OR lower(coalesce(city,'')) LIKE ? ESCAPE '\\')"
                + " AND (?='' OR lower(coalesce(brands,'')) LIKE ? ESCAPE '\\' OR EXISTS ("
                + "SELECT 1 FROM supplier_offer o JOIN product p ON p.id=o.product_id "
                + "WHERE o.store_id=party.store_id AND o.supplier_id=party.id AND o.active "
                + "AND (lower(coalesce(o.brand,'')) LIKE ? ESCAPE '\\' "
                + "OR lower(coalesce(p.brand,'')) LIKE ? ESCAPE '\\')))"; 
        String columns = "SELECT id,name,email,phone,document,"
                + "COALESCE(NULLIF(concat_ws(', ',NULLIF(address_street,''),NULLIF(address_number,''),"
                + "NULLIF(address_district,''),NULLIF(city,''),NULLIF(state,''),NULLIF(postal_code,'')),''),address) AS address,"
                + "address_street,address_number,address_district,postal_code,state,active,representative_name,"
                + "whatsapp,city,"
                + "COALESCE(NULLIF(concat_ws(', ',NULLIF(products,''),"
                + "(SELECT string_agg(DISTINCT p.name, ', ' ORDER BY p.name) FROM supplier_offer o "
                + "JOIN product p ON p.id=o.product_id WHERE o.supplier_id=party.id "
                + "AND o.store_id=party.store_id AND o.active)),''),'') AS products,"
                + "brands,minimum_order,quantity_discount,payment_terms,delivery_time,"
                + "freight_terms,return_policy,warranty_policy";
        return db.page(columns + from + " ORDER BY name,id", "SELECT count(*)" + from, page, size,
                actor.storeId(), kind, pattern,
                city == null || city.isBlank() ? "" : city.trim(), cityPattern,
                brand == null || brand.isBlank() ? "" : brand.trim(), brandPattern, brandPattern, brandPattern);
    }

    private String likePattern(String value) {
        return "%" + (value == null ? "" : value.trim().toLowerCase(Locale.ROOT))
                .replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_") + "%";
    }

    public Map<String, Object> save(Actor actor, UUID key, String kind, UUID id, Contact body) {
        kind(kind);
        UUID result =
                gate.run(
                        actor,
                        key,
                        "contact:" + kind + ":" + id,
                        body,
                        () -> {
                            UUID target = id == null ? UUID.randomUUID() : id;
                            if (kind.equals("SUPPLIER") && (body.name() == null || body.name().isBlank()))
                                throw new BusinessRuleException("Informe o nome da empresa fornecedora.");
                            String name = body.name() != null && !body.name().isBlank()
                                    ? body.name().trim()
                                    : id == null
                                        ? (kind.equals("SUPPLIER") ? "Fornecedor " : "Cliente ")
                                          + target.toString().substring(0, 8)
                                        : db.one("SELECT name FROM party WHERE id=? AND store_id=? AND kind=?",
                                            id, actor.storeId(), kind).get("name").toString();
                            if (id == null)
                                db.jdbc.update(
                                        "INSERT INTO"
                                            + " party(id,store_id,kind,name,email,phone,document,address,address_street,address_number,address_district,postal_code,state,active,representative_name,whatsapp,city,products,brands,minimum_order,quantity_discount,payment_terms,delivery_time,freight_terms,return_policy,warranty_policy)"
                                            + " VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)",
                                        target,
                                        actor.storeId(),
                                        kind,
                                        name,
                                        Db.optional(body.email(), 254),
                                        Db.optional(body.phone(), 40),
                                        Db.optional(body.document(), 30),
                                        Db.optional(body.address(), 500),
                                        Db.optional(body.addressStreet(), 160),
                                        Db.optional(body.addressNumber(), 30),
                                        Db.optional(body.addressDistrict(), 120),
                                        Db.optional(body.postalCode(), 12),
                                        body.state() == null || body.state().isBlank() ? null : body.state().trim().toUpperCase(Locale.ROOT),
                                        body.active(),
                                        Db.optional(body.representativeName(), 160), Db.optional(body.whatsapp(), 40),
                                        Db.optional(body.city(), 120), Db.optional(body.products(), 1000),
                                        Db.optional(body.brands(), 1000), Db.optional(body.minimumOrder(), 200),
                                        Db.optional(body.quantityDiscount(), 500), Db.optional(body.paymentTerms(), 500),
                                        Db.optional(body.deliveryTime(), 160), Db.optional(body.freightTerms(), 300),
                                        Db.optional(body.returnPolicy(), 1000), Db.optional(body.warrantyPolicy(), 1000));
                            else {
                                db.one(
                                        "SELECT id FROM party WHERE id=? AND store_id=? AND kind=?"
                                                + " FOR UPDATE",
                                        id,
                                        actor.storeId(),
                                        kind);
                                db.jdbc.update(
                                        "UPDATE party SET"
                                            + " name=?,email=?,phone=?,document=?,address=?,address_street=?,address_number=?,address_district=?,postal_code=?,state=?,active=?,representative_name=?,whatsapp=?,city=?,products=?,brands=?,minimum_order=?,quantity_discount=?,payment_terms=?,delivery_time=?,freight_terms=?,return_policy=?,warranty_policy=?,updated_at=now()"
                                            + " WHERE id=?",
                                        name,
                                        Db.optional(body.email(), 254),
                                        Db.optional(body.phone(), 40),
                                        Db.optional(body.document(), 30),
                                        Db.optional(body.address(), 500),
                                        Db.optional(body.addressStreet(), 160),
                                        Db.optional(body.addressNumber(), 30),
                                        Db.optional(body.addressDistrict(), 120),
                                        Db.optional(body.postalCode(), 12),
                                        body.state() == null || body.state().isBlank() ? null : body.state().trim().toUpperCase(Locale.ROOT),
                                        body.active(),
                                        Db.optional(body.representativeName(), 160), Db.optional(body.whatsapp(), 40),
                                        Db.optional(body.city(), 120), Db.optional(body.products(), 1000),
                                        Db.optional(body.brands(), 1000), Db.optional(body.minimumOrder(), 200),
                                        Db.optional(body.quantityDiscount(), 500), Db.optional(body.paymentTerms(), 500),
                                        Db.optional(body.deliveryTime(), 160), Db.optional(body.freightTerms(), 300),
                                        Db.optional(body.returnPolicy(), 1000), Db.optional(body.warrantyPolicy(), 1000), id);
                            }
                            db.audit(
                                    actor,
                                    id == null ? "CONTACT_CREATED" : "CONTACT_UPDATED",
                                    target,
                                    kind + ": " + name);
                            return target;
                        });
        return detail(actor, result, kind);
    }

    public Map<String, Object> deactivate(Actor actor, UUID key, UUID id, String kind) {
        kind(kind);
        gate.run(actor, key, "contact-deactivate:" + kind + ":" + id, Map.of("id", id), () -> {
            var row = db.one("SELECT name,active FROM party WHERE id=? AND store_id=? AND kind=? FOR UPDATE",
                    id, actor.storeId(), kind);
            if (!Boolean.TRUE.equals(row.get("active"))) return id;
            db.jdbc.update("UPDATE party SET active=false,updated_at=now() WHERE id=? AND store_id=? AND kind=?",
                    id, actor.storeId(), kind);
            db.audit(actor, "CONTACT_DEACTIVATED", id, kind + ": " + row.get("name"));
            return id;
        });
        return detail(actor, id, kind);
    }

    @Transactional(readOnly = true)
    public Map<String, Object> detail(Actor actor, UUID id, String kind) {
        var result =
                db.one(
                        "SELECT id,kind,name,email,phone,document,"
                                + "COALESCE(NULLIF(concat_ws(', ',NULLIF(address_street,''),NULLIF(address_number,''),"
                                + "NULLIF(address_district,''),NULLIF(city,''),NULLIF(state,''),NULLIF(postal_code,'')),''),address) AS address,"
                                + "address_street,address_number,address_district,postal_code,state,active,representative_name,"
                                + "whatsapp,city,products,brands,minimum_order,quantity_discount,payment_terms,delivery_time,"
                                + "freight_terms,return_policy,warranty_policy FROM party WHERE"
                                + " id=? AND store_id=? AND kind=?",
                        id,
                        actor.storeId(),
                        kind(kind));
        result.put(
                "sales",
                db.rows(
                        "SELECT id,channel,status,total,created_at FROM sale WHERE customer_id=?"
                                + " AND store_id=? ORDER BY created_at DESC LIMIT 100",
                        id,
                        actor.storeId()));
        result.put(
                "accounts",
                db.rows(
                        "SELECT id,direction,description,amount,paid,due_date,status FROM"
                            + " financial_account WHERE party_id=? AND store_id=? ORDER BY due_date"
                            + " DESC LIMIT 100",
                        id,
                        actor.storeId()));
        if ("SUPPLIER".equals(kind)) {
            var offers = db.rows(
                    "SELECT o.id,o.product_id,p.code AS product_code,p.name AS product_name,"
                            + "p.brand AS product_brand,o.brand AS supplier_brand,"
                            + "o.supplier_product_code,o.unit_cost,o.minimum_order_quantity,"
                            + "o.quoted_at,o.valid_until,o.delivery_days,o.freight_cost,o.active "
                            + "FROM supplier_offer o JOIN product p ON p.id=o.product_id "
                            + "WHERE o.store_id=? AND o.supplier_id=? "
                            + "ORDER BY o.active DESC,p.name,o.quoted_at DESC,o.id",
                    actor.storeId(), id);
            for (var offer : offers) {
                offer.put("tiers", db.rows(
                        "SELECT id,minimum_quantity,unit_cost FROM supplier_offer_tier "
                                + "WHERE offer_id=? ORDER BY minimum_quantity",
                        Db.id(offer, "id")));
            }
            result.put("supplierOffers", offers);
            result.put("purchaseOrders", db.rows(
                    "SELECT id,status,total,due_date,note,freight_cost,created_at "
                            + "FROM purchase_order WHERE store_id=? AND supplier_id=? "
                            + "ORDER BY created_at DESC LIMIT 100",
                    actor.storeId(), id));
        } else {
            result.put("supplierOffers", List.of());
            result.put("purchaseOrders", List.of());
        }
        return result;
    }
}
