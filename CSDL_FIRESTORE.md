# CSDL Firestore - QLKHO (Cap nhat theo bang nghiep vu)

Tai lieu nay cap nhat theo cac bang trong de cuong ban gui:

- Roles
- Users
- Categories
- Products
- Inventory
- Import_Orders
- Export_Orders
- Audit_Logs
- Transactions
- Order_Items

Luu y: Firestore la NoSQL nen khong dung `INT auto increment` nhu SQL. Cac khoa `*_id` se dung `string` (doc id) va tham chieu logic qua field.

## 1) Role chinh thuc

- `ADMIN`
- `MANAGER`
- `STAFF`

## 2) Cau truc collections de xai trong Firestore

## `roles/{roleId}`

Tuong ung bang `Roles`.

- `role_id` (`string`) - ma vai tro (`admin`, `manager`, `staff`)
- `role_name` (`string`) - ten hien thi
- `description` (`string?`)

Vi du:

```json
{
  "role_id": "admin",
  "role_name": "Admin",
  "description": "Toan quyen he thong"
}
```

---

## `users/{userId}`

Tuong ung bang `Users`.

- `user_id` (`string`) - bang doc id
- `name` (`string`)
- `email` (`string`)
- `password` (`string?`) - khong khuyen nghi luu plaintext; Firebase Auth quan ly mat khau
- `role_id` (`string`) - `admin` | `manager` | `staff`
- `created_at` (`Timestamp`)

Ngoai ra de tuong thich code hien tai, co the giu them:

- `uid` (`string`)
- `role` (`string`) - `ADMIN` | `MANAGER` | `STAFF`
- `createdAt` (`Timestamp`)

Vi du:

```json
{
  "user_id": "uid_dev",
  "uid": "uid_dev",
  "name": "Dev Admin",
  "email": "dev@qlkho.local",
  "role_id": "admin",
  "role": "ADMIN",
  "created_at": "2026-03-24T00:00:00.000Z",
  "createdAt": "2026-03-24T00:00:00.000Z"
}
```

---

## `categories/{categoryId}`

Tuong ung bang `Categories`.

- `category_id` (`string`)
- `category_name` (`string`)
- `description` (`string?`)

Vi du:

```json
{
  "category_id": "cat_001",
  "category_name": "Vat tu dong goi",
  "description": "Carton, bang keo, xop"
}
```

---

## `products/{productId}`

Tuong ung bang `Products`.

- `product_id` (`string`)
- `product_name` (`string`)
- `category_id` (`string`)
- `qr_code` (`string`) - de nghi bang chinh `product_id`
- `price` (`number?`)
- `description` (`string?`)
- `created_at` (`Timestamp`)

Field tuong thich code hien tai:

- `name` (`string`)
- `sku` (`string`)
- `qrCode` (`string`)
- `stock` (`int`)
- `minimumStock` (`int`)
- `createdAt` (`Timestamp`)

Vi du:

```json
{
  "product_id": "prod_001",
  "product_name": "Thung carton A1",
  "category_id": "cat_001",
  "qr_code": "prod_001",
  "price": 15000,
  "description": "Quy cach 60x40",
  "created_at": "2026-03-24T00:00:00.000Z",
  "name": "Thung carton A1",
  "sku": "SKU-A1",
  "qrCode": "prod_001",
  "stock": 120,
  "minimumStock": 20,
  "createdAt": "2026-03-24T00:00:00.000Z"
}
```

---

## `inventory/{inventoryId}`

Tuong ung bang `Inventory`.

- `inventory_id` (`string`)
- `product_id` (`string`)
- `warehouse_id` (`string`)
- `quantity` (`int`)
- `updated_at` (`Timestamp`)

Vi du:

```json
{
  "inventory_id": "inv_001",
  "product_id": "prod_001",
  "warehouse_id": "wh_001",
  "quantity": 120,
  "updated_at": "2026-03-24T00:00:00.000Z"
}
```

---

## `import_orders/{importId}`

Tuong ung bang `Import_Orders`.

- `import_id` (`string`)
- `supplier` (`string?`)
- `import_date` (`Timestamp`)
- `created_by` (`string`)
- `status` (`string`) - `pending` | `approved` | `rejected`

---

## `export_orders/{exportId}`

Tuong ung bang `Export_Orders`.

- `export_id` (`string`)
- `destination` (`string?`)
- `export_date` (`Timestamp`)
- `created_by` (`string`)
- `status` (`string`) - `pending` | `approved` | `rejected`

---

## `order_items/{itemId}`

Tuong ung bang `Order_Items`.

- `item_id` (`string`)
- `order_type` (`string`) - `import` | `export`
- `order_id` (`string`) - tham chieu `import_orders` hoac `export_orders`
- `product_id` (`string`)
- `quantity` (`int`)

---

## `transactions/{transactionId}`

Tuong ung bang `Transactions` + lich su giao dich hien tai.

- `transaction_id` (`string`)
- `product_id` (`string`)
- `warehouse_id` (`string`)
- `quantity` (`int`)
- `transaction_type` (`string`) - `import` | `export`
- `transaction_date` (`Timestamp`)

Field dang duoc app dung:

- `id`, `productId`, `productName`, `productQr`
- `type` (`IMPORT` | `EXPORT`)
- `status` (`PENDING` | `APPROVED` | `REJECTED`)
- `createdBy`, `approvedBy`
- `createdAt`, `approvedAt`

---

## `audit_logs/{logId}`

Tuong ung bang `Audit_Logs`.

- `log_id` (`string`)
- `user_id` (`string`)
- `action` (`string`)
- `timestamp` (`Timestamp`)
- `metadata` (`map?`)

## 3) Quan he du lieu logic

- `users.role_id` -> `roles.role_id`
- `products.category_id` -> `categories.category_id`
- `inventory.product_id` -> `products.product_id`
- `import_orders.created_by` / `export_orders.created_by` -> `users.user_id`
- `order_items.order_id` -> `import_orders.import_id` hoac `export_orders.export_id`
- `transactions.product_id` -> `products.product_id`
- `transactions.user_id` / `createdBy` / `approvedBy` -> `users.user_id`

## 4) Mapping voi code hien tai

Project dang chay chu yeu tren 3 collection:

- `users`
- `products`
- `transactions`

De tranh vo code, nen giu cac field cu (`name`, `qrCode`, `createdAt`, `role`) va bo sung field moi song song (`product_name`, `qr_code`, `created_at`, `role_id`) trong giai doan chuyen doi.

## 5) Rules RBAC (tom tat)

- `STAFF`: tao giao dich / scan QR theo quyen.
- `MANAGER`: duyet giao dich (update `status`).
- `ADMIN`: toan quyen user/product/transaction/settings.

## 6) Index khuyen nghi

- `transactions`: `(createdAt DESC)`, `(status ASC, createdAt DESC)`, `(productId ASC, createdAt DESC)`
- `products`: `(qrCode ASC)`, `(stock ASC)`
- `users`: `(email ASC)`, `(role ASC)`

## 7) Ghi chu quan trong

- Khong luu plaintext password trong Firestore cho production.
- `email` nen unique (kiem tra app + Cloud Functions neu can chan race-condition).
- Neu can ma so tang dan nhu SQL (`INT`), tao them `sequence` service; mac dinh Firestore khuyen dung string id.
