import 'package:flutter/material.dart';

class AppLocalizations {
  static const Map<String, Map<String, String>> _localizedStrings = {
    'es': {
      'app_title': 'Tiendala',
      'welcome': 'Bienvenido a Tiendala',
      'products': 'Productos',
      'proforma': 'Proforma',
      'settings': 'Configuración',
      'logout': 'Cerrar sesión',
      'login': 'Iniciar sesión',
      'add_product': 'Agregar producto',
      'edit_product': 'Editar producto',
      'delete_product': 'Eliminar producto',
      'product_name': 'Nombre del producto',
      'price': 'Precio',
      'stock': 'Stock',
      'category': 'Categoría',
      'barcode': 'Código de barras',
      'scan': 'Escanear',
      'save': 'Guardar',
      'cancel': 'Cancelar',
      'delete': 'Eliminar',
      'edit': 'Editar',
      'sync': 'Sincronizar',
      'syncing': 'Sincronizando...',
      'sync_failed': 'Error en sincronización',
      'sync_success': 'Sincronización completada',
      'offline': 'Sin conexión',
      'online': 'Conectado',
      'dark_mode': 'Modo oscuro',
      'light_mode': 'Modo claro',
      'language': 'Idioma',
      'currency': 'Moneda',
      'backup': 'Respaldo',
      'backup_data': 'Respaldar datos',
      'restore': 'Restaurar',
      'analytics': 'Reportes',
      'daily_sales': 'Ventas diarias',
      'top_products': 'Productos más vendidos',
      'total_revenue': 'Ingresos totales',
      'average_sale': 'Venta promedio',
      'total_sales': 'Total de ventas',
      'quantity': 'Cantidad',
      'date': 'Fecha',
      'no_data': 'Sin datos disponibles',
      'error': 'Error',
      'success': 'Éxito',
      'confirm': 'Confirmar',
      'are_you_sure': '¿Estás seguro?',
    },
    'en': {
      'app_title': 'Tiendala',
      'welcome': 'Welcome to Tiendala',
      'products': 'Products',
      'proforma': 'Proforma',
      'settings': 'Settings',
      'logout': 'Sign out',
      'login': 'Sign in',
      'add_product': 'Add product',
      'edit_product': 'Edit product',
      'delete_product': 'Delete product',
      'product_name': 'Product name',
      'price': 'Price',
      'stock': 'Stock',
      'category': 'Category',
      'barcode': 'Barcode',
      'scan': 'Scan',
      'save': 'Save',
      'cancel': 'Cancel',
      'delete': 'Delete',
      'edit': 'Edit',
      'sync': 'Sync',
      'syncing': 'Syncing...',
      'sync_failed': 'Sync failed',
      'sync_success': 'Sync completed',
      'offline': 'Offline',
      'online': 'Online',
      'dark_mode': 'Dark mode',
      'light_mode': 'Light mode',
      'language': 'Language',
      'currency': 'Currency',
      'backup': 'Backup',
      'backup_data': 'Backup data',
      'restore': 'Restore',
      'analytics': 'Reports',
      'daily_sales': 'Daily sales',
      'top_products': 'Top selling products',
      'total_revenue': 'Total revenue',
      'average_sale': 'Average sale',
      'total_sales': 'Total sales',
      'quantity': 'Quantity',
      'date': 'Date',
      'no_data': 'No data available',
      'error': 'Error',
      'success': 'Success',
      'confirm': 'Confirm',
      'are_you_sure': 'Are you sure?',
    },
    'pt': {
      'app_title': 'Tiendala',
      'welcome': 'Bem-vindo à Tiendala',
      'products': 'Produtos',
      'proforma': 'Proforma',
      'settings': 'Configurações',
      'logout': 'Sair',
      'login': 'Entrar',
      'add_product': 'Adicionar produto',
      'edit_product': 'Editar produto',
      'delete_product': 'Excluir produto',
      'product_name': 'Nome do produto',
      'price': 'Preço',
      'stock': 'Estoque',
      'category': 'Categoria',
      'barcode': 'Código de barras',
      'scan': 'Escanear',
      'save': 'Salvar',
      'cancel': 'Cancelar',
      'delete': 'Excluir',
      'edit': 'Editar',
      'sync': 'Sincronizar',
      'syncing': 'Sincronizando...',
      'sync_failed': 'Falha na sincronização',
      'sync_success': 'Sincronização concluída',
      'offline': 'Desconectado',
      'online': 'Conectado',
      'dark_mode': 'Modo escuro',
      'light_mode': 'Modo claro',
      'language': 'Idioma',
      'currency': 'Moeda',
      'backup': 'Backup',
      'backup_data': 'Fazer backup',
      'restore': 'Restaurar',
      'analytics': 'Relatórios',
      'daily_sales': 'Vendas diárias',
      'top_products': 'Produtos mais vendidos',
      'total_revenue': 'Receita total',
      'average_sale': 'Venda média',
      'total_sales': 'Total de vendas',
      'quantity': 'Quantidade',
      'date': 'Data',
      'no_data': 'Sem dados disponíveis',
      'error': 'Erro',
      'success': 'Sucesso',
      'confirm': 'Confirmar',
      'are_you_sure': 'Tem certeza?',
    },
  };

  final String locale;

  AppLocalizations({this.locale = 'es'});

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        AppLocalizations();
  }

  String t(String key) {
    return _localizedStrings[locale]?[key] ?? key;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return ['es', 'en', 'pt'].contains(locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) {
    return Future.value(AppLocalizations(locale: locale.languageCode));
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
