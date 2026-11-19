# KKV Cotton Customer API Mapping Specification

This document maps all customer application features to the Spring Boot REST backend (`kkvcotton_admin_backend`). It distinguishes between **currently available active endpoints** and **future customer-specific endpoints**, specifying exact payload and response contracts.

---

## 1. Available Storefront Public Endpoints

The following endpoints are currently implemented, publicly accessible without authentication, and integrated directly into the customer application:

### 1.1 Banners
- **Endpoint**: `GET /api/v1/banners/active`
- **Purpose**: Retrieves currently airing promotional hero banners for the customer home page.
- **Response Format**:
  ```json
  {
    "status": "SUCCESS",
    "message": "Active banners fetched successfully",
    "data": [
      {
        "id": 1,
        "title": "Pure Chettinad Cotton Sarees",
        "subtitle": "Authentic Handcrafted Elegance",
        "imageUrl": "https://images.unsplash.com/photo-1610030469983-98e550d6193c",
        "targetUrl": "/categories/chettinad-cotton-sarees",
        "displayOrder": 1,
        "isActive": true
      }
    ]
  }
  ```

### 1.2 Categories
- **Endpoint**: `GET /api/v1/categories/tree`
- **Purpose**: Retrieves complete hierarchical category taxonomy for navigation menus, category carousels, and filter drawers.
- **Response Format**:
  ```json
  {
    "status": "SUCCESS",
    "message": "Category tree retrieved successfully",
    "data": [
      {
        "id": 1,
        "name": "Cotton Sarees",
        "slug": "cotton-sarees",
        "description": "Pure cotton woven handloom sarees",
        "imageUrl": "/images/categories/sarees.jpg",
        "displayOrder": 1,
        "children": [
          {
            "id": 2,
            "name": "Chettinad Cotton",
            "slug": "chettinad-cotton",
            "parentId": 1,
            "children": []
          }
        ]
      }
    ]
  }
  ```
- **Endpoint**: `GET /api/v1/categories/slug/{slug}`
- **Purpose**: Fetches category details by URL slug for the `/categories/:slug` screen.

### 1.3 Products & Catalog
- **Endpoint**: `GET /api/v1/products`
- **Query Parameters**:
  - `search`: Full-text search term
  - `categoryId`: Category identifier filter
  - `status`: Filter by status (`ACTIVE`)
  - `page`: Page index (0-based)
  - `size`: Items per page (e.g., 12 or 24)
  - `sort`: Sort string (e.g., `createdAt,desc` or `price,asc`)
- **Purpose**: Drives customer catalog listing, search results, new arrivals, and featured sections.
- **Response Format**: Standard `PagedResponse<ProductResponse>` with pagination metadata (`pageNumber`, `pageSize`, `totalElements`, `totalPages`, `last`).
- **Endpoint**: `GET /api/v1/products/slug/{slug}`
- **Purpose**: Fetches complete product details, specifications, price tiers, and inventory stock for the `/products/:slug` screen.
- **Endpoint**: `GET /api/v1/products/{id}/variants`
- **Purpose**: Fetches size/color variants and SKU inventory levels.

---

## 2. Customer Endpoint Specifications (Contract Mapping)

For endpoints not yet implemented on the Spring Boot backend, the Flutter customer application implements robust offline/local fallbacks (e.g., local guest cart, local wishlist, mock-free graceful degradation) and maps to the following target backend contracts:

### 2.1 Customer Authentication (`/api/v1/customer/auth`)

#### A. Customer Registration
- **Method**: `POST`
- **Path**: `/api/v1/customer/auth/register`
- **Request Body**:
  ```json
  {
    "firstName": "Ananya",
    "lastName": "Ramaswamy",
    "email": "ananya@example.com",
    "phoneNumber": "+919876543210",
    "password": "SecurePassword123!"
  }
  ```
- **Success Response (201 Created)**:
  ```json
  {
    "status": "SUCCESS",
    "message": "Registration successful",
    "data": {
      "token": "eyJhbGciOiJIUzI1NiIsInR5cCI...",
      "customer": {
        "id": 101,
        "name": "Ananya Ramaswamy",
        "email": "ananya@example.com",
        "phoneNumber": "+919876543210"
      }
    }
  }
  ```

#### B. Customer Login
- **Method**: `POST`
- **Path**: `/api/v1/customer/auth/login`
- **Request Body**:
  ```json
  {
    "email": "ananya@example.com",
    "password": "SecurePassword123!"
  }
  ```
- **Success Response (200 OK)**:
  ```json
  {
    "status": "SUCCESS",
    "message": "Login successful",
    "data": {
      "token": "eyJhbGciOiJIUzI1NiIsInR5cCI...",
      "customer": {
        "id": 101,
        "name": "Ananya Ramaswamy",
        "email": "ananya@example.com"
      }
    }
  }
  ```

#### C. Forgot Password
- **Method**: `POST`
- **Path**: `/api/v1/customer/auth/forgot-password`
- **Request Body**: `{ "email": "customer@example.com" }`

---

### 2.2 Customer Cart (`/api/v1/customer/cart`)
*Note: Guest cart operates locally in Riverpod and syncs when authenticated.*
- **`GET /api/v1/customer/cart`**: Fetches server-persisted cart items.
- **`POST /api/v1/customer/cart/items`**: Adds product or variant (`{ "productId": 1, "variantId": 2, "quantity": 1 }`).
- **`PUT /api/v1/customer/cart/items/{itemId}`**: Updates item quantity (`{ "quantity": 2 }`).
- **`DELETE /api/v1/customer/cart/items/{itemId}`**: Removes item from cart.

---

### 2.3 Customer Orders & Checkout (`/api/v1/customer/orders`)

#### A. Place Order
- **Method**: `POST`
- **Path**: `/api/v1/customer/orders`
- **Request Body**:
  ```json
  {
    "shippingAddress": {
      "fullName": "Ananya Ramaswamy",
      "addressLine1": "12 Handloom Avenue, Anna Nagar",
      "addressLine2": "Near Cotton Silk Complex",
      "city": "Chennai",
      "state": "Tamil Nadu",
      "postalCode": "600040",
      "phoneNumber": "+919876543210"
    },
    "paymentMethod": "RAZORPAY",
    "items": [
      {
        "productId": 5,
        "variantId": 12,
        "quantity": 1,
        "unitPrice": 1899.00
      }
    ],
    "subtotal": 1899.00,
    "shippingFee": 0.00,
    "tax": 94.95,
    "total": 1993.95
  }
  ```
- **Success Response (201 Created)**:
  ```json
  {
    "status": "SUCCESS",
    "message": "Order created successfully",
    "data": {
      "orderId": "KKV-ORD-2026-9021",
      "totalAmount": 1993.95,
      "razorpayOrderId": "order_Hkg83hjsd83",
      "currency": "INR",
      "orderStatus": "PENDING_PAYMENT"
    }
  }
  ```

#### B. Customer Order History
- **`GET /api/v1/customer/orders`**: Paged list of past orders for authenticated customer.
- **`GET /api/v1/customer/orders/{orderId}`**: Detailed timeline and breakdown of a specific order.

---

### 2.4 Razorpay Payment Flow
1. Client submits checkout data to `/api/v1/customer/orders`.
2. Backend returns `razorpayOrderId` and amount in paise.
3. Flutter client opens Razorpay Standard Checkout SDK / Web popup.
4. On completion, client submits signature verification:
   - **`POST /api/v1/customer/payments/razorpay/verify`**
   - **Payload**:
     ```json
     {
       "orderId": "KKV-ORD-2026-9021",
       "razorpayOrderId": "order_Hkg83hjsd83",
       "razorpayPaymentId": "pay_Hkg83jkals91",
       "razorpaySignature": "38a9d8c..."
     }
     ```
