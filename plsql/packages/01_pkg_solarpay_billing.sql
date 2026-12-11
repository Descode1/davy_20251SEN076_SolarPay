-- ============================================================
-- File: 01_pkg_solarpay_billing.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Package spec and body grouping SolarPay's billing
--              constants, functions, procedures, explicit bulk
--              cursor, and private internal helper subprograms.
-- ============================================================

CREATE OR REPLACE PACKAGE pkg_solarpay_billing AS
    -- Shared configuration constants
    c_rate_per_wh     CONSTANT NUMBER(10,4) := 0.5000;
    c_min_topup       CONSTANT account_transactions.amount%TYPE := 1.00;
    c_bulk_limit      CONSTANT PLS_INTEGER := 100;

    -- Status and transaction type constants
    c_status_active   CONSTANT prepaid_accounts.account_status%TYPE := 'ACTIVE';
    c_status_suspend  CONSTANT prepaid_accounts.account_status%TYPE := 'SUSPENDED';
    c_status_closed   CONSTANT prepaid_accounts.account_status%TYPE := 'CLOSED';
    c_tx_topup        CONSTANT account_transactions.transaction_type%TYPE := 'TOP_UP';
    c_tx_charge       CONSTANT account_transactions.transaction_type%TYPE := 'ENERGY_CHARGE';

    -- Public calculation, validation, and lookup functions
    FUNCTION calc_energy_cost (
        p_consumption_wh IN consumption_records.consumption_wh%TYPE,
        p_rate_per_wh    IN NUMBER DEFAULT c_rate_per_wh
    ) RETURN account_transactions.amount%TYPE;

    FUNCTION is_account_active (
        p_account_id IN prepaid_accounts.account_id%TYPE
    ) RETURN VARCHAR2;

    FUNCTION get_account_balance (
        p_account_id IN prepaid_accounts.account_id%TYPE
    ) RETURN prepaid_accounts.current_balance%TYPE;

    -- Public transactional procedures
    PROCEDURE top_up_account (
        p_account_id        IN     prepaid_accounts.account_id%TYPE,
        p_amount            IN     account_transactions.amount%TYPE,
        p_payment_method    IN     account_transactions.payment_method%TYPE,
        p_payment_reference IN     account_transactions.payment_reference%TYPE,
        p_new_balance       IN OUT prepaid_accounts.current_balance%TYPE,
        p_transaction_id    OUT    account_transactions.transaction_id%TYPE
    );

    PROCEDURE charge_energy_usage (
        p_account_id     IN     prepaid_accounts.account_id%TYPE,
        p_consumption_wh IN     consumption_records.consumption_wh%TYPE,
        p_charged_amount OUT    account_transactions.amount%TYPE,
        p_balance        IN OUT prepaid_accounts.current_balance%TYPE
    );

    PROCEDURE process_hourly_billing (
        p_start_hour      IN  consumption_records.hour_index%TYPE,
        p_end_hour        IN  consumption_records.hour_index%TYPE,
        p_processed_count OUT PLS_INTEGER,
        p_total_billed    OUT account_transactions.amount%TYPE,
        p_commit          IN  BOOLEAN DEFAULT FALSE
    );
END pkg_solarpay_billing;
/

SHOW ERRORS PACKAGE pkg_solarpay_billing;

CREATE OR REPLACE PACKAGE BODY pkg_solarpay_billing AS

    -- ========================================================
    -- PRIVATE HELPER: Generate next transaction_id
    -- Hidden from callers to enforce consistent ID allocation.
    -- ========================================================
    FUNCTION next_transaction_id
        RETURN account_transactions.transaction_id%TYPE
    IS
        l_next_id account_transactions.transaction_id%TYPE;
    BEGIN
        SELECT NVL(MAX(transaction_id), 0) + 1
        INTO l_next_id
        FROM account_transactions;

        RETURN l_next_id;
    END next_transaction_id;

    -- ========================================================
    -- PRIVATE HELPER: Lock account and ensure it is not CLOSED
    -- ========================================================
    FUNCTION lock_writable_account (
        p_account_id IN prepaid_accounts.account_id%TYPE
    ) RETURN prepaid_accounts%ROWTYPE
    IS
        l_rec            prepaid_accounts%ROWTYPE;
        e_account_closed EXCEPTION;
    BEGIN
        SELECT *
        INTO l_rec
        FROM prepaid_accounts
        WHERE account_id = p_account_id
        FOR UPDATE;

        IF l_rec.account_status = c_status_closed THEN
            RAISE e_account_closed;
        END IF;

        RETURN l_rec;
    EXCEPTION
        WHEN e_account_closed THEN
            RAISE_APPLICATION_ERROR(
                -20014,
                'Prepaid account ID ' || p_account_id || ' is CLOSED and cannot be modified.'
            );
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(
                -20001,
                'Prepaid account ID ' || p_account_id || ' was not found.'
            );
    END lock_writable_account;

    -- ========================================================
    -- PUBLIC FUNCTIONS
    -- ========================================================
    FUNCTION calc_energy_cost (
        p_consumption_wh IN consumption_records.consumption_wh%TYPE,
        p_rate_per_wh    IN NUMBER DEFAULT c_rate_per_wh
    ) RETURN account_transactions.amount%TYPE
    IS
        l_rate NUMBER(10,4);
        e_negative_consumption EXCEPTION;
        e_invalid_rate         EXCEPTION;
    BEGIN
        l_rate := NVL(p_rate_per_wh, c_rate_per_wh);

        IF p_consumption_wh < 0 THEN
            RAISE e_negative_consumption;
        END IF;

        IF l_rate <= 0 THEN
            RAISE e_invalid_rate;
        END IF;

        RETURN ROUND(NVL(p_consumption_wh, 0) * l_rate, 2);
    EXCEPTION
        WHEN e_negative_consumption THEN
            RAISE_APPLICATION_ERROR(
                -20010,
                'Consumption value cannot be negative (' || p_consumption_wh || ' Wh).'
            );
        WHEN e_invalid_rate THEN
            RAISE_APPLICATION_ERROR(
                -20011,
                'Tariff rate per Wh must be greater than zero.'
            );
    END calc_energy_cost;

    FUNCTION is_account_active (
        p_account_id IN prepaid_accounts.account_id%TYPE
    ) RETURN VARCHAR2
    IS
        l_status prepaid_accounts.account_status%TYPE;
    BEGIN
        IF p_account_id IS NULL THEN
            RAISE_APPLICATION_ERROR(-20012, 'Account ID cannot be NULL.');
        END IF;

        SELECT account_status
        INTO l_status
        FROM prepaid_accounts
        WHERE account_id = p_account_id;

        RETURN CASE WHEN l_status = c_status_active THEN 'Y' ELSE 'N' END;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RETURN 'N';
        WHEN OTHERS THEN
            RAISE_APPLICATION_ERROR(-20099, 'Account check failed: ' || SQLERRM);
    END is_account_active;

    FUNCTION get_account_balance (
        p_account_id IN prepaid_accounts.account_id%TYPE
    ) RETURN prepaid_accounts.current_balance%TYPE
    IS
        l_balance prepaid_accounts.current_balance%TYPE;
    BEGIN
        IF p_account_id IS NULL THEN
            RAISE_APPLICATION_ERROR(-20012, 'Account ID cannot be NULL.');
        END IF;

        SELECT current_balance
        INTO l_balance
        FROM prepaid_accounts
        WHERE account_id = p_account_id;

        RETURN l_balance;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(
                -20001,
                'Prepaid account ID ' || p_account_id || ' was not found.'
            );
        WHEN OTHERS THEN
            RAISE_APPLICATION_ERROR(-20099, 'Balance lookup failed: ' || SQLERRM);
    END get_account_balance;

    -- ========================================================
    -- PUBLIC PROCEDURES
    -- ========================================================
    PROCEDURE top_up_account (
        p_account_id        IN     prepaid_accounts.account_id%TYPE,
        p_amount            IN     account_transactions.amount%TYPE,
        p_payment_method    IN     account_transactions.payment_method%TYPE,
        p_payment_reference IN     account_transactions.payment_reference%TYPE,
        p_new_balance       IN OUT prepaid_accounts.current_balance%TYPE,
        p_transaction_id    OUT    account_transactions.transaction_id%TYPE
    )
    IS
        l_acct_rec       prepaid_accounts%ROWTYPE;
        l_tx_id          account_transactions.transaction_id%TYPE;
        e_invalid_amount EXCEPTION;
        e_missing_method EXCEPTION;
    BEGIN
        SAVEPOINT sp_pkg_top_up;

        IF p_amount IS NULL OR p_amount < c_min_topup THEN
            RAISE e_invalid_amount;
        END IF;

        IF TRIM(p_payment_method) IS NULL THEN
            RAISE e_missing_method;
        END IF;

        l_acct_rec := lock_writable_account(p_account_id);
        l_tx_id := next_transaction_id();

        INSERT INTO account_transactions (
            transaction_id, account_id, transaction_type, amount,
            transaction_date, payment_method, payment_reference, description
        )
        VALUES (
            l_tx_id, p_account_id, c_tx_topup, p_amount,
            SYSDATE, UPPER(TRIM(p_payment_method)),
            NULLIF(TRIM(p_payment_reference), ''),
            'Package top-up via ' || UPPER(TRIM(p_payment_method))
        );

        p_new_balance := l_acct_rec.current_balance + p_amount;

        UPDATE prepaid_accounts
        SET current_balance = p_new_balance,
            account_status = CASE
                WHEN l_acct_rec.account_status = c_status_suspend THEN c_status_active
                ELSE l_acct_rec.account_status
            END
        WHERE account_id = p_account_id;

        p_transaction_id := l_tx_id;
    EXCEPTION
        WHEN e_invalid_amount THEN
            ROLLBACK TO sp_pkg_top_up;
            RAISE_APPLICATION_ERROR(-20010, 'Top-up amount must be at least ' || c_min_topup || '.');
        WHEN e_missing_method THEN
            ROLLBACK TO sp_pkg_top_up;
            RAISE_APPLICATION_ERROR(-20013, 'Payment method is required.');
        WHEN DUP_VAL_ON_INDEX THEN
            ROLLBACK TO sp_pkg_top_up;
            RAISE_APPLICATION_ERROR(-20003, 'Duplicate payment reference: ' || p_payment_reference || '.');
        WHEN OTHERS THEN
            ROLLBACK TO sp_pkg_top_up;
            RAISE;
    END top_up_account;

    PROCEDURE charge_energy_usage (
        p_account_id     IN     prepaid_accounts.account_id%TYPE,
        p_consumption_wh IN     consumption_records.consumption_wh%TYPE,
        p_charged_amount OUT    account_transactions.amount%TYPE,
        p_balance        IN OUT prepaid_accounts.current_balance%TYPE
    )
    IS
        l_acct_rec             prepaid_accounts%ROWTYPE;
        l_charge               account_transactions.amount%TYPE;
        l_tx_id                account_transactions.transaction_id%TYPE;
        e_not_active           EXCEPTION;
        e_insufficient_balance EXCEPTION;
    BEGIN
        SAVEPOINT sp_pkg_charge;

        l_acct_rec := lock_writable_account(p_account_id);

        IF l_acct_rec.account_status <> c_status_active THEN
            RAISE e_not_active;
        END IF;

        l_charge := calc_energy_cost(p_consumption_wh);

        IF l_charge = 0 THEN
            p_charged_amount := 0;
            p_balance := l_acct_rec.current_balance;
            RETURN;
        END IF;

        IF l_acct_rec.current_balance < l_charge THEN
            RAISE e_insufficient_balance;
        END IF;

        l_tx_id := next_transaction_id();

        INSERT INTO account_transactions (
            transaction_id, account_id, transaction_type, amount,
            transaction_date, payment_method, payment_reference, description
        )
        VALUES (
            l_tx_id, p_account_id, c_tx_charge, l_charge,
            SYSDATE, NULL, NULL,
            'Package energy deduction for ' || NVL(p_consumption_wh, 0) || ' Wh'
        );

        p_balance := l_acct_rec.current_balance - l_charge;
        p_charged_amount := l_charge;

        UPDATE prepaid_accounts
        SET current_balance = p_balance,
            account_status = CASE
                WHEN p_balance = 0 THEN c_status_suspend
                ELSE account_status
            END
        WHERE account_id = p_account_id;
    EXCEPTION
        WHEN e_not_active THEN
            ROLLBACK TO sp_pkg_charge;
            RAISE_APPLICATION_ERROR(
                -20014,
                'Prepaid account ID ' || p_account_id || ' is ' || l_acct_rec.account_status || ' and cannot be charged.'
            );
        WHEN e_insufficient_balance THEN
            ROLLBACK TO sp_pkg_charge;
            RAISE_APPLICATION_ERROR(
                -20016,
                'Insufficient balance (' || l_acct_rec.current_balance || ') for charge of ' || l_charge || '.'
            );
        WHEN OTHERS THEN
            ROLLBACK TO sp_pkg_charge;
            RAISE;
    END charge_energy_usage;

    PROCEDURE process_hourly_billing (
        p_start_hour      IN  consumption_records.hour_index%TYPE,
        p_end_hour        IN  consumption_records.hour_index%TYPE,
        p_processed_count OUT PLS_INTEGER,
        p_total_billed    OUT account_transactions.amount%TYPE,
        p_commit          IN  BOOLEAN DEFAULT FALSE
    )
    IS
        CURSOR cur_consumption IS
            SELECT
                cr.consumption_id,
                cr.system_id,
                cr.hour_index,
                cr.consumption_wh,
                p.account_id,
                p.current_balance
            FROM consumption_records cr
            JOIN installations i
                ON cr.system_id = i.system_id
            JOIN prepaid_accounts p
                ON i.installation_id = p.installation_id
            WHERE cr.hour_index BETWEEN p_start_hour AND p_end_hour
              AND p.account_status = c_status_active
              AND cr.consumption_wh > 0
            ORDER BY cr.hour_index, cr.consumption_id;

        TYPE t_cur_tab     IS TABLE OF cur_consumption%ROWTYPE;
        TYPE t_tx_id_tab   IS TABLE OF account_transactions.transaction_id%TYPE INDEX BY PLS_INTEGER;
        TYPE t_acct_id_tab IS TABLE OF prepaid_accounts.account_id%TYPE INDEX BY PLS_INTEGER;
        TYPE t_amount_tab  IS TABLE OF account_transactions.amount%TYPE INDEX BY PLS_INTEGER;
        TYPE t_desc_tab    IS TABLE OF account_transactions.description%TYPE INDEX BY PLS_INTEGER;
        TYPE t_bal_map     IS TABLE OF prepaid_accounts.current_balance%TYPE INDEX BY PLS_INTEGER;

        l_rows        t_cur_tab;
        l_tx_ids      t_tx_id_tab;
        l_acct_ids    t_acct_id_tab;
        l_amounts     t_amount_tab;
        l_descs       t_desc_tab;
        l_bal_cache   t_bal_map;

        l_next_tx_id  account_transactions.transaction_id%TYPE;
        l_charge      account_transactions.amount%TYPE;
        l_idx         PLS_INTEGER;
        l_total       account_transactions.amount%TYPE := 0;
        l_count       PLS_INTEGER := 0;

        e_invalid_range EXCEPTION;
    BEGIN
        SAVEPOINT sp_pkg_bulk_billing;

        IF p_start_hour IS NULL OR p_end_hour IS NULL OR p_start_hour > p_end_hour THEN
            RAISE e_invalid_range;
        END IF;

        l_next_tx_id := next_transaction_id();

        OPEN cur_consumption;
        LOOP
            FETCH cur_consumption BULK COLLECT INTO l_rows LIMIT c_bulk_limit;
            EXIT WHEN l_rows.COUNT = 0;

            l_tx_ids.DELETE;
            l_acct_ids.DELETE;
            l_amounts.DELETE;
            l_descs.DELETE;
            l_idx := 0;

            FOR i IN 1 .. l_rows.COUNT LOOP
                l_charge := calc_energy_cost(l_rows(i).consumption_wh);

                IF l_charge > 0 THEN
                    IF NOT l_bal_cache.EXISTS(l_rows(i).account_id) THEN
                        l_bal_cache(l_rows(i).account_id) := l_rows(i).current_balance;
                    END IF;

                    IF l_bal_cache(l_rows(i).account_id) >= l_charge THEN
                        l_idx := l_idx + 1;
                        l_tx_ids(l_idx) := l_next_tx_id;
                        l_acct_ids(l_idx) := l_rows(i).account_id;
                        l_amounts(l_idx) := l_charge;
                        l_descs(l_idx) := 'Package bulk billing: system ' || l_rows(i).system_id ||
                                          ', hour ' || l_rows(i).hour_index;

                        l_bal_cache(l_rows(i).account_id) := l_bal_cache(l_rows(i).account_id) - l_charge;
                        l_next_tx_id := l_next_tx_id + 1;
                        l_total := l_total + l_charge;
                        l_count := l_count + 1;
                    END IF;
                END IF;
            END LOOP;

            IF l_idx > 0 THEN
                FORALL j IN 1 .. l_idx
                    INSERT INTO account_transactions (
                        transaction_id, account_id, transaction_type, amount,
                        transaction_date, payment_method, payment_reference, description
                    )
                    VALUES (
                        l_tx_ids(j), l_acct_ids(j), c_tx_charge, l_amounts(j),
                        SYSDATE, NULL, NULL, l_descs(j)
                    );

                FORALL j IN 1 .. l_idx
                    UPDATE prepaid_accounts
                    SET current_balance = current_balance - l_amounts(j),
                        account_status = CASE
                            WHEN current_balance - l_amounts(j) = 0 THEN c_status_suspend
                            ELSE account_status
                        END
                    WHERE account_id = l_acct_ids(j);
            END IF;
        END LOOP;
        CLOSE cur_consumption;

        p_processed_count := l_count;
        p_total_billed := ROUND(l_total, 2);

        IF p_commit THEN
            COMMIT;
        END IF;
    EXCEPTION
        WHEN e_invalid_range THEN
            IF cur_consumption%ISOPEN THEN
                CLOSE cur_consumption;
            END IF;
            ROLLBACK TO sp_pkg_bulk_billing;
            RAISE_APPLICATION_ERROR(-20018, 'Invalid hour range supplied to process_hourly_billing.');
        WHEN OTHERS THEN
            IF cur_consumption%ISOPEN THEN
                CLOSE cur_consumption;
            END IF;
            ROLLBACK TO sp_pkg_bulk_billing;
            RAISE_APPLICATION_ERROR(-20099, 'Package bulk billing failed: ' || SQLERRM);
    END process_hourly_billing;

END pkg_solarpay_billing;
/

SHOW ERRORS PACKAGE BODY pkg_solarpay_billing;
