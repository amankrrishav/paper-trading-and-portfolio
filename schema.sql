DROP TABLE IF EXISTS idempotency_keys;

DROP TABLE IF EXISTS entries;

DROP TABLE IF EXISTS transfers;

DROP TABLE IF EXISTS orders;

DROP TABLE IF EXISTS prices;

DROP TABLE IF EXISTS accounts;

DROP TABLE IF EXISTS users;

CREATE TABLE  users(
    id SERIAL PRIMARY KEY,
    name TEXT NOT NULL,
    email TEXT NOT NULL UNIQUE,
    hashed_password TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE accounts(
    id SERIAL PRIMARY KEY,
    user_id INT NOT NULL REFERENCES users(id),
    symbol TEXT NOT NULL,
    balance NUMERIC(12,2) NOT NULL DEFAULT 0, --keeping (12,2) instead of (20,4) --for INR(Ruppee,Paise)
    is_market BOOLEAN NOT NULL DEFAULT false,
    CHECK(is_market OR balance >=0),
    UNIQUE(user_id, symbol)
);

CREATE TABLE prices(
    symbol TEXT PRIMARY KEY,
    price NUMERIC(12,2) NOT NULL CHECK(price >0),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE orders(
    id SERIAL PRIMARY KEY,
    user_id INT NOT NULL REFERENCES users(id),
    type TEXT NOT NULL CHECK(type IN('BUY','SELL')),
    symbol TEXT NOT NULL REFERENCES prices(symbol),
    quantity INT NOT NULL CHECK(quantity>0),
    price NUMERIC(12,2) NOT NULL CHECK(price>0),
    status TEXT NOT NULL CHECK(status IN('FILLED', 'REJECTED')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE transfers(
    id SERIAL PRIMARY KEY,
    user_id INT NOT NULL REFERENCES users(id),
    order_id INT REFERENCES orders(id) UNIQUE,
    type TEXT NOT NULL CHECK(type IN('DEPOSIT','REVERSAL','BUY','SELL')),
    memo TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE entries(
    id SERIAL PRIMARY KEY,
    transfer_id INT NOT NULL REFERENCES transfers(id),
    account_id INT NOT NULL REFERENCES accounts(id),
    amount NUMERIC(12,2) NOT NULL CHECK(amount <> 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE idempotency_keys(
    id SERIAL PRIMARY KEY,
    user_id INT NOT NULL REFERENCES users(id),
    order_id INT  REFERENCES orders(id),
    request_hash TEXT NOT NULL,
    key UUID NOT NULL,
    response_status INT,
    response JSONB,
    UNIQUE(user_id, key)
);

CREATE INDEX ON entries (account_id, created_at);

CREATE INDEX ON orders (user_id, created_at);

CREATE INDEX ON orders (status, symbol);