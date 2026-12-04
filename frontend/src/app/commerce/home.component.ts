import { Component, inject, computed, signal } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { switchMap, of, forkJoin, catchError } from 'rxjs';
import { RouterLink } from '@angular/router';
import { AuthService } from '../auth/auth.service';
import { UiIconComponent } from '../shared/ui-icon.component';

type WeeklyProduct = { productId?: string; name: string; quantity: string | number; grossRevenue?: string | number };

@Component({
  standalone: true,
  imports: [RouterLink, UiIconComponent],
  templateUrl: './home.component.html',
  styleUrls: ['./ui.scss', './home.component.scss'],
})
export class HomeComponent {
  readonly auth = inject(AuthService);
  private readonly http = inject(HttpClient);
  readonly searchTerm = signal('');
  readonly activeGroup = signal<'all' | 'estoque' | 'comercial' | 'financeiro'>('all');
  readonly updating = signal(false);
  readonly productsTotal = signal<number | null>(null);
  readonly lowStockTotal = signal<number | null>(null);
  readonly supplierTotal = signal<number | null>(null);
  readonly stockCostValue = signal<string | null>(null);
  readonly weeklyProducts = signal<WeeklyProduct[]>([]);
  readonly todaySales = signal<number | null>(null);
  readonly todayRevenue = signal<string | null>(null);
  readonly lastUpdated = signal('');
  readonly summaryError = signal('');
  readonly filteredLinks = computed(() => {
    const search = this.searchTerm().toLocaleLowerCase('pt-BR');
    const group = this.activeGroup();
    return this.links.filter((link) => this.has(link.roles)
      && (group === 'all' || link.group === group)
      && (link.title.toLocaleLowerCase('pt-BR').includes(search)
        || link.description.toLocaleLowerCase('pt-BR').includes(search)));
  });

  constructor() { this.refreshDashboard(); }

  refreshDashboard(): void {
    if (this.updating()) return;
    this.summaryError.set('');
    this.updating.set(true);
    const canProducts = this.has(['OWNER','MANAGER','STOCKKEEPER']);
    const canInventory = this.has(['OWNER','MANAGER','STOCKKEEPER','SELLER','CASHIER']);
    const canReports = this.has(['OWNER','MANAGER','FINANCE']);
    const canSuppliers = this.has(['OWNER','MANAGER','STOCKKEEPER','FINANCE']);
    const products$ = canProducts
      ? this.http.get<{ totalElements: number }>('/api/admin/products', { params: { active: 'true', size: 1 } }).pipe(catchError(() => { this.summaryError.set('Alguns indicadores não foram carregados. Tente Atualizar dados.'); return of(null); }))
      : of(null);
    const lowStock$ = canInventory
      ? this.http.get<{ id: string }[]>('/api/admin/inventory/locations').pipe(
          switchMap((locations) => locations.length
            ? this.http.get<{ totalElements: number }>('/api/admin/inventory/balances',
                { params: { locationId: locations[0].id, onlyLow: true, size: 1 } })
            : of(null)), catchError(() => { this.summaryError.set('Alguns indicadores não foram carregados. Tente Atualizar dados.'); return of(null); }))
      : of(null);
    const report$ = canReports
      ? this.http.get<{ sales: number; revenue: string }>('/api/admin/reports',
          { params: { start: this.todayLocal(), end: this.todayLocal() } }).pipe(catchError(() => { this.summaryError.set('Alguns indicadores não foram carregados. Tente Atualizar dados.'); return of(null); }))
      : of(null);
    const weekly$ = canReports
      ? this.http.get<{ products: WeeklyProduct[]; stockCostValue: string }>('/api/admin/reports',
          { params: { start: this.daysAgoLocal(6), end: this.todayLocal() } }).pipe(catchError(() => { this.summaryError.set('Alguns indicadores não foram carregados. Tente Atualizar dados.'); return of(null); }))
      : of(null);
    const suppliers$ = canSuppliers
      ? this.http.get<{ totalElements: number }>('/api/admin/contacts/SUPPLIER', { params: { page: 0, size: 1 } })
          .pipe(catchError(() => { this.summaryError.set('Alguns indicadores não foram carregados. Tente Atualizar dados.'); return of(null); }))
      : of(null);
    forkJoin({ products: products$, lowStock: lowStock$, report: report$, weekly: weekly$, suppliers: suppliers$ }).subscribe({
      next: (result) => {
        this.productsTotal.set(result.products?.totalElements ?? null);
        this.lowStockTotal.set(result.lowStock?.totalElements ?? null);
        this.todaySales.set(result.report?.sales ?? null);
        this.todayRevenue.set(result.report?.revenue ?? null);
        this.supplierTotal.set(result.suppliers?.totalElements ?? null);
        this.stockCostValue.set(result.weekly?.stockCostValue ?? null);
        this.weeklyProducts.set(result.weekly?.products?.slice(0, 10) ?? []);
        this.lastUpdated.set(new Intl.DateTimeFormat('pt-BR', { timeStyle: 'short' }).format(new Date()));
        this.updating.set(false);
      },
      error: () => {
        this.summaryError.set('Não foi possível consultar os indicadores. Tente Atualizar dados.');
        this.updating.set(false);
      },
    });
  }

  private dateLocal(date: Date): string {
    const parts = new Intl.DateTimeFormat('en-US', { timeZone: 'America/Sao_Paulo', year: 'numeric', month: '2-digit', day: '2-digit' }).formatToParts(date);
    const part = (type: string) => parts.find((p) => p.type === type)!.value;
    return part('year') + '-' + part('month') + '-' + part('day');
  }

  private todayLocal(): string { return this.dateLocal(new Date()); }

  private daysAgoLocal(days: number): string {
    return this.dateLocal(new Date(Date.now() - days * 24 * 60 * 60 * 1000));
  }

  formattedStockValue(): string {
    const value = this.stockCostValue();
    return value === null ? '—' : new Intl.NumberFormat('pt-BR', { style: 'currency', currency: 'BRL' }).format(Number(value));
  }

  topProductWidth(quantity: string | number): number {
    const max = Math.max(1, ...this.weeklyProducts().map(product => Number(product.quantity) || 0));
    return Math.max(3, Math.min(100, (Number(quantity) || 0) / max * 100));
  }

  formattedRevenue(): string {
    const value = this.todayRevenue();
    if (value === null) return '—';
    return new Intl.NumberFormat('pt-BR', { style: 'currency', currency: 'BRL' }).format(Number(value));
  }

  filterModules(text: string): void { this.searchTerm.set(text); }
  chooseGroup(group: 'all' | 'estoque' | 'comercial' | 'financeiro'): void { this.activeGroup.set(group); }
  has(roles: string[]): boolean {
    return this.auth.currentUser()?.roles.some((role) => roles.includes(role)) ?? false;
  }
  readonly links = [
    { group: 'comercial', path: '/admin/sales', icon: 'cart', title: 'Vendas e pedidos', description: 'Orçamentos, vendas e pedidos em um só lugar.', roles: ['OWNER', 'MANAGER', 'SELLER', 'CASHIER'] },
    { group: 'estoque', path: '/admin/inventory', icon: 'package', title: 'Estoque', description: 'Saldos, mínimos e movimentações auditadas.', roles: ['OWNER', 'MANAGER', 'SELLER', 'CASHIER', 'STOCKKEEPER'] },
    { group: 'estoque', path: '/admin/products', icon: 'boxes', title: 'Produtos', description: 'Organize o catálogo e os preços da loja.', roles: ['OWNER', 'MANAGER', 'STOCKKEEPER'] },
    { group: 'estoque', path: '/admin/purchases', icon: 'vendors', title: 'Compras', description: 'Pedidos ao fornecedor e recebimentos.', roles: ['OWNER', 'MANAGER', 'STOCKKEEPER'] },
    { group: 'financeiro', path: '/admin/finance', icon: 'graph', title: 'Financeiro', description: 'Contas a pagar, a receber e liquidações.', roles: ['OWNER', 'MANAGER', 'FINANCE'] },
    { group: 'financeiro', path: '/admin/reports', icon: 'file', title: 'Relatórios', description: 'Acompanhe o resultado das operações.', roles: ['OWNER', 'MANAGER', 'FINANCE'] },
    { group: 'comercial', path: '/admin/customers', icon: 'people', title: 'Clientes', description: 'Consulte e organize os contatos.', roles: ['OWNER', 'MANAGER', 'SELLER', 'CASHIER', 'FINANCE'] },
  ];
}
