import { Component, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { ActivatedRoute, RouterLink } from '@angular/router';
import { AuthService } from '../auth/auth.service';
import { HttpClient } from '@angular/common/http';
import { ActionStatusComponent } from './action-status.component';
import { Row, Page, createAction, money, quantity, date, label, detail } from './ui';
@Component({
  standalone: true,
  imports: [FormsModule, RouterLink, ActionStatusComponent],
  templateUrl: './contacts.component.html',
  styleUrls: ['./ui.scss','./contacts.component.scss'],
})
export class ContactsComponent {
  private readonly http = inject(HttpClient);
  private readonly route = inject(ActivatedRoute);
  private readonly auth = inject(AuthService);
  canManageMaterials(): boolean { return this.auth.currentUser()?.roles.some(r=>['OWNER','MANAGER','STOCKKEEPER'].includes(r)) ?? false; }
  canManageContacts(): boolean { return this.auth.currentUser()?.roles.some(r=>['OWNER','MANAGER'].includes(r)) ?? false; }
  readonly action = createAction();
  readonly rows = signal<Row[]>([]);
  readonly selected = signal<Row | null>(null);
  readonly error = signal('');
  readonly loading = signal(false);
  readonly kind = this.route.snapshot.data['kind'] as string;
  readonly explanation = this.kind === 'SUPPLIER' ? 'Empresas que fornecem materiais. Quantidades e movimentações ficam em Estoque.' : 'Contatos de clientes e seu histórico.';

  readonly title = this.kind === 'CUSTOMER' ? 'Clientes' : 'Fornecedores';
  readonly money = money;
  readonly quantity = quantity;
  readonly date = date;
  readonly label = label;
  query = '';
  cityFilter = '';
  brandFilter = '';
  page = 0;
  total = 0;
  editing: string | null = null;
  open = false;
  form = { name: '', email: '', phone: '', document: '', address: '', addressStreet: '', addressNumber: '', addressDistrict: '', postalCode: '', state: '', active: true, representativeName: '', whatsapp: '', city: '', products: '', brands: '', minimumOrder: '', quantityDiscount: '', paymentTerms: '', deliveryTime: '', freightTerms: '', returnPolicy: '', warrantyPolicy: '' };
  constructor() {
    this.load();
  }
  load() {
    this.loading.set(true);
    this.http
      .get<Page>('/api/admin/contacts/' + this.kind, {
        params: { query: this.query, city: this.cityFilter, brand: this.brandFilter, page: this.page, size: 100 },
      })
      .subscribe({
        next: (r) => {
          this.rows.set(r.content);
          this.total = r.totalElements;
          this.loading.set(false);
        },
        error: (e) => {
          this.error.set(detail(e));
          this.loading.set(false);
        },
      });
  }
  edit(row?: Row) {
    this.editing = row?.id ?? null;
    this.form = {
      name: row?.['name'] ?? '',
      email: row?.['email'] ?? '',
      phone: row?.['phone'] ?? '',
      document: row?.['document'] ?? '',
      address: row?.['address'] ?? '',
      addressStreet: row?.['addressStreet'] ?? '',
      addressNumber: row?.['addressNumber'] ?? '',
      addressDistrict: row?.['addressDistrict'] ?? '',
      postalCode: row?.['postalCode'] ?? '',
      state: row?.['state'] ?? '',
      active: row?.['active'] ?? true,
      representativeName: row?.['representativeName'] ?? '', whatsapp: row?.['whatsapp'] ?? '', city: row?.['city'] ?? '', products: row?.['products'] ?? '', brands: row?.['brands'] ?? '', minimumOrder: row?.['minimumOrder'] ?? '', quantityDiscount: row?.['quantityDiscount'] ?? '', paymentTerms: row?.['paymentTerms'] ?? '', deliveryTime: row?.['deliveryTime'] ?? '', freightTerms: row?.['freightTerms'] ?? '', returnPolicy: row?.['returnPolicy'] ?? '', warrantyPolicy: row?.['warrantyPolicy'] ?? '',
    };
    this.open = true;
  }
  save() {
    this.action.submit(
      '/api/admin/contacts/' + this.kind + (this.editing ? '/' + this.editing : ''),
      this.form,
      () => {
        this.open = false;
        this.load();
      },
      this.editing ? 'PUT' : 'POST',
    );
  }

  maskBrazilianPhone(value: unknown): string {
    let digits = String(value ?? '').replace(/\D/g, '');
    if (digits.startsWith('55') && (digits.length === 12 || digits.length === 13)) digits = digits.slice(2);
    digits = digits.slice(0, 11);
    if (digits.length <= 2) return digits;
    const ddd = digits.slice(0, 2);
    const number = digits.slice(2);
    if (number.length <= 4) return '(' + ddd + ') ' + number;
    if (number.length <= 8) return '(' + ddd + ') ' + number.slice(0, 4) + '-' + number.slice(4);
    return '(' + ddd + ') ' + number.slice(0, 5) + '-' + number.slice(5, 9);
  }

  brandTags(value: unknown): string[] {
    return [...new Set(String(value ?? '').split(/[;,]/).map(item => item.trim()).filter(Boolean))];
  }

  whatsappUrl(value: unknown): string | null {
    const digits = String(value ?? '').replace(/\D/g, '');
    const local = digits.startsWith('55') ? digits.slice(2) : digits;
    const allSame = local.length > 0 && local.split('').every(digit => digit === local[0]);
    if (local.length < 10 || local.length > 11 || local.startsWith('00') || allSame) return null;
    return 'https://wa.me/55' + local;
  }

  deactivate(row: Row): void {
    if (!row['active'] || this.action.locked()) return;
    if (!window.confirm('Desativar este cadastro? O histórico de compras e movimentações será preservado.')) return;
    this.action.submit('/api/admin/contacts/' + this.kind + '/' + row.id + '/deactivate', {}, () => this.load());
  }

  exporting = false;

  exportSuppliers(): void {
    if (this.kind !== 'SUPPLIER' || this.exporting) return;
    this.exporting = true;
    const all: Row[] = [];
    const query = this.query;
    const loadPage = (page: number, expectedTotal?: number): void => {
      this.http.get<Page>('/api/admin/contacts/SUPPLIER', {
        params: { query, city: this.cityFilter, brand: this.brandFilter, page, size: 100 },
      }).subscribe({
        next: (result) => {
          all.push(...result.content);
          const total = result.totalElements ?? expectedTotal ?? all.length;
          if (all.length < total && result.content.length > 0) {
            loadPage(page + 1, total);
            return;
          }
          this.downloadSuppliersCsv(all);
          this.exporting = false;
        },
        error: (e) => {
          this.error.set('Não foi possível exportar todos os fornecedores. ' + detail(e));
          this.exporting = false;
        },
      });
    };
    loadPage(0);
  }

  private downloadSuppliersCsv(rows: Row[]): void {
    const headers = ['Empresa','Representante comercial','Telefone','WhatsApp','E-mail','Rua','Número','Bairro','CEP','Cidade','UF','Endereço complementar','Produtos vinculados','Marcas','Pedido mínimo','Preços e descontos por quantidade','Condições de pagamento','Prazo de entrega','Valor/condições do frete','Política de troca','Garantia','Ativo'];
    const keys = ['name','representativeName','phone','whatsapp','email','addressStreet','addressNumber','addressDistrict','postalCode','city','state','address','products','brands','minimumOrder','quantityDiscount','paymentTerms','deliveryTime','freightTerms','returnPolicy','warrantyPolicy','active'];
    const escapeCell = (value: unknown) => {
      let text = String(value ?? '');
      // Evita que planilhas interpretem dados do cadastro como fórmulas.
      if (/^[\s\u0000-\u001f]*[=+@-]/.test(text)) text = "'" + text;
      return '"' + text.replace(/"/g, '""') + '"';
    };
    const lines = [headers, ...rows.map(row => keys.map(key =>
      key === 'active' ? (row[key] ? 'Sim' : 'Não') : row[key]))];
    const csv = '\uFEFF' + lines.map(line => line.map(escapeCell).join(';')).join('\r\n');
    const blob = new Blob([csv], { type: 'text/csv;charset=utf-8' });
    const url = URL.createObjectURL(blob);
    const anchor = document.createElement('a');
    anchor.href = url;
    anchor.download = 'fornecedores-merceria.csv';
    document.body.appendChild(anchor);
    anchor.click();
    anchor.remove();
    URL.revokeObjectURL(url);
  }

  history(row: Row) {
    this.http
      .get<Row>('/api/admin/contacts/' + this.kind + '/' + row.id)
      .subscribe({ next: (r) => this.selected.set(r), error: (e) => this.error.set(detail(e)) });
  }
}
