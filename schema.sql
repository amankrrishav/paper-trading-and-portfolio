DROP TABLE IF EXISTS idempotency_keys;

DROP TABLE IF EXISTS entries;

DROP TABLE IF EXISTS orders;

DROP TABLE IF EXISTS accounts;

DROP TABLE IF EXISTS users;

CREATE TABLE  users(
    id SERIAL PRIMARY KEY,
    names TEXT NOT NULL
);

CREATE TABLE accounts(
    id SERIAL PRIMARY KEY,
    user_id INT NOT NULL REFERENCES users(id),
    ticker TEXT NOT NULL,
    balance NUMERIC(12,2) NOT NULL DEFAULT 0,
    is_market BOOLEAN NOT NULL DEFAULT false,
    CHECK(is_market OR balance >=0),
    UNIQUE(user_id, ticker)
);

CREATE TABLE orders(
    id SERIAL PRIMARY KEY,
    user_id INT NOT NULL REFERENCES users(id),
    type TEXT NOT NULL CHECK(type IN('BUY','SELL')),
    ticker TEXT NOT NULL,
    quantity INT NOT NULL CHECK(quantity>0),
    price NUMERIC(12,2) NOT NULL CHECK(price>0),
    issued_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    status TEXT NOT NULL CHECK(status IN('FILLED', 'REJECTED'))
);

CREATE TABLE entries(
    id SERIAL PRIMARY KEY,
    transfer_id INT NOT NULL,
    account_id INT NOT NULL REFERENCES accounts(id),
    amount NUMERIC(12,2) NOT NULL CHECK(amount <> 0)
);

CREATE TABLE idempotency_keys(
    id SERIAL PRIMARY KEY,
    user_id INT NOT NULL REFERENCES users(id),
    order_id INT NOT NULL REFERENCES orders(id),
    request_hash TEXT NOT NULL,
    key UUID NOT NULL,
    response JSONB NOT NULL,
    UNIQUE(user_id, key)
);