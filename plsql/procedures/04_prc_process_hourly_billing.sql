-- ============================================================
-- File: 04_prc_process_hourly_billing.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Explicit cursor + BULK COLLECT + FORALL batch
--              procedure that bills consumption readings for
--              ACTIVE prepaid accounts within an hour range.
-- ============================================================

CREATE OR REPLACE PROCEDURE prc_process_hourly_billing (
    p_start_hour      IN  consumption_records.hour_index%TYPE,
    p_end_hour        IN  consumption_records.hour_index%TYPE,
    p_processed_count OUT PLS_INTEGER,
    p_total_billed    OUT account_transactions.amount%TYPE,
    p_commit          IN  BOOLEAN DEFAULT FALSE
)
IS
    c_bulk_limit      CONSTANT PLS_INTEGER := 100;
    c_status_active   CONSTANT prepaid_accounts.account_status%TYPE := 'ACTIVE';
    c_status_suspend  CONSTANT prepaid_accounts.account_status%TYPE := 'SUSPENDED';
    c_tx_charge       CONSTANT account_transactions.transaction_type%TYPE := 'ENERGY_CHARGE';

    -- Explicit cursor joining consumption readings to active prepaid accounts.
    CURSOR cur_hourly_consumption IS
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

    TYPE t_cur_tab IS TABLE OF cur_hourly_consumption%ROWTYPE;
    l_batch_rows t_cur_tab;

    TYPE t_tx_id_tab   IS TABLE OF account_transactions.transaction_id%TYPE INDEX BY PLS_INTEGER;
    TYPE t_acct_id_tab IS TABLE OF prepaid_accounts.account_id%TYPE INDEX BY PLS_INTEGER;
    TYPE t_amount_tab  IS TABLE OF account_transactions.amount%TYPE INDEX BY PLS_INTEGER;
    TYPE t_desc_tab    IS TABLE OF account_transactions.description%TYPE INDEX BY PLS_INTEGER;
    TYPE t_bal_map     IS TABLE OF prepaid_accounts.current_balance%TYPE INDEX BY PLS_INTEGER;

    l_tx_ids      t_tx_id_tab;
    l_acct_ids    t_acct_id_tab;
    l_amounts     t_amount_tab;
    l_descs       t_desc_tab;
    l_bal_cache   t_bal_map;

    l_next_tx_id  account_transactions.transaction_id%TYPE;
    l_charge      account_transactions.amount%TYPE;
    l_bill_idx    PLS_INTEGER;
    l_total       account_transactions.amount%TYPE := 0;
    l_count       PLS_INTEGER := 0;

    e_invalid_range EXCEPTION;
BEGIN
    SAVEPOINT sp_hourly_billing;

    IF p_start_hour IS NULL OR p_end_hour IS NULL OR p_start_hour > p_end_hour THEN
        RAISE e_invalid_range;
    END IF;

    SELECT NVL(MAX(transaction_id), 0) + 1
    INTO l_next_tx_id
    FROM account_transactions;

    OPEN cur_hourly_consumption;
    LOOP
        FETCH cur_hourly_consumption BULK COLLECT INTO l_batch_rows LIMIT c_bulk_limit;
        EXIT WHEN l_batch_rows.COUNT = 0;

        l_tx_ids.DELETE;
        l_acct_ids.DELETE;
        l_amounts.DELETE;
        l_descs.DELETE;
        l_bill_idx := 0;

        FOR i IN 1 .. l_batch_rows.COUNT LOOP
            l_charge := fn_calc_energy_cost(l_batch_rows(i).consumption_wh);

            IF l_charge > 0 THEN
                IF NOT l_bal_cache.EXISTS(l_batch_rows(i).account_id) THEN
                    l_bal_cache(l_batch_rows(i).account_id) := l_batch_rows(i).current_balance;
                END IF;

                IF l_bal_cache(l_batch_rows(i).account_id) >= l_charge THEN
                    l_bill_idx := l_bill_idx + 1;
                    l_tx_ids(l_bill_idx) := l_next_tx_id;
                    l_acct_ids(l_bill_idx) := l_batch_rows(i).account_id;
                    l_amounts(l_bill_idx) := l_charge;
                    l_descs(l_bill_idx) := 'Bulk billing: system ' || l_batch_rows(i).system_id ||
                                           ', hour ' || l_batch_rows(i).hour_index;

                    l_bal_cache(l_batch_rows(i).account_id) := l_bal_cache(l_batch_rows(i).account_id) - l_charge;
                    l_next_tx_id := l_next_tx_id + 1;
                    l_total := l_total + l_charge;
                    l_count := l_count + 1;
                END IF;
            END IF;
        END LOOP;

        IF l_bill_idx > 0 THEN
            -- Bulk insert energy charge transactions in one context switch.
            FORALL j IN 1 .. l_bill_idx
                INSERT INTO account_transactions (
                    transaction_id,
                    account_id,
                    transaction_type,
                    amount,
                    transaction_date,
                    payment_method,
                    payment_reference,
                    description
                )
                VALUES (
                    l_tx_ids(j),
                    l_acct_ids(j),
                    c_tx_charge,
                    l_amounts(j),
                    SYSDATE,
                    NULL,
                    NULL,
                    l_descs(j)
                );

            -- Bulk deduct balances and suspend depleted accounts.
            FORALL j IN 1 .. l_bill_idx
                UPDATE prepaid_accounts
                SET current_balance = current_balance - l_amounts(j),
                    account_status = CASE
                        WHEN current_balance - l_amounts(j) = 0 THEN c_status_suspend
                        ELSE account_status
                    END
                WHERE account_id = l_acct_ids(j);
        END IF;
    END LOOP;
    CLOSE cur_hourly_consumption;

    p_processed_count := l_count;
    p_total_billed := ROUND(l_total, 2);

    IF p_commit THEN
        COMMIT;
    END IF;

EXCEPTION
    WHEN e_invalid_range THEN
        IF cur_hourly_consumption%ISOPEN THEN
            CLOSE cur_hourly_consumption;
        END IF;
        ROLLBACK TO sp_hourly_billing;
        RAISE_APPLICATION_ERROR(
            -20018,
            'Invalid hour range: p_start_hour must be <= p_end_hour and neither may be NULL.'
        );
    WHEN OTHERS THEN
        IF cur_hourly_consumption%ISOPEN THEN
            CLOSE cur_hourly_consumption;
        END IF;
        ROLLBACK TO sp_hourly_billing;
        RAISE_APPLICATION_ERROR(
            -20099,
            'Bulk hourly billing failed: ' || SQLERRM
        );
END prc_process_hourly_billing;
/

SHOW ERRORS PROCEDURE prc_process_hourly_billing;
