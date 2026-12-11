-- ============================================================
-- File: 02_prc_charge_energy_usage.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Procedure to charge a prepaid account for Wh
--              energy usage, record an ENERGY_CHARGE row, and
--              suspend the account when balance reaches zero.
-- ============================================================

CREATE OR REPLACE PROCEDURE prc_charge_energy_usage (
    p_account_id     IN     prepaid_accounts.account_id%TYPE,
    p_consumption_wh IN     consumption_records.consumption_wh%TYPE,
    p_charged_amount OUT    account_transactions.amount%TYPE,
    p_balance        IN OUT prepaid_accounts.current_balance%TYPE
)
IS
    c_tx_charge       CONSTANT account_transactions.transaction_type%TYPE := 'ENERGY_CHARGE';
    c_status_active   CONSTANT prepaid_accounts.account_status%TYPE := 'ACTIVE';
    c_status_suspend  CONSTANT prepaid_accounts.account_status%TYPE := 'SUSPENDED';

    l_account_rec     prepaid_accounts%ROWTYPE;
    l_charge          account_transactions.amount%TYPE;
    l_next_tx_id      account_transactions.transaction_id%TYPE;

    e_account_inactive     EXCEPTION;
    e_insufficient_balance EXCEPTION;
BEGIN
    SAVEPOINT sp_charge_usage;

    -- Lock target account to serialize concurrent balance deductions.
    SELECT *
    INTO l_account_rec
    FROM prepaid_accounts
    WHERE account_id = p_account_id
    FOR UPDATE;

    IF l_account_rec.account_status <> c_status_active THEN
        RAISE e_account_inactive;
    END IF;

    l_charge := fn_calc_energy_cost(p_consumption_wh);

    -- Zero or missing consumption incurs no monetary transaction.
    IF l_charge = 0 THEN
        p_charged_amount := 0;
        p_balance := l_account_rec.current_balance;
        RETURN;
    END IF;

    IF l_account_rec.current_balance < l_charge THEN
        RAISE e_insufficient_balance;
    END IF;

    SELECT NVL(MAX(transaction_id), 0) + 1
    INTO l_next_tx_id
    FROM account_transactions;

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
        l_next_tx_id,
        p_account_id,
        c_tx_charge,
        l_charge,
        SYSDATE,
        NULL,
        NULL,
        'Energy deduction for ' || NVL(p_consumption_wh, 0) || ' Wh'
    );

    p_balance := l_account_rec.current_balance - l_charge;
    p_charged_amount := l_charge;

    UPDATE prepaid_accounts
    SET current_balance = p_balance,
        account_status = CASE
            WHEN p_balance = 0 THEN c_status_suspend
            ELSE account_status
        END
    WHERE account_id = p_account_id;

EXCEPTION
    WHEN e_account_inactive THEN
        ROLLBACK TO sp_charge_usage;
        RAISE_APPLICATION_ERROR(
            -20014,
            'Prepaid account ID ' || p_account_id || ' is ' || l_account_rec.account_status || ' and cannot be charged.'
        );
    WHEN e_insufficient_balance THEN
        ROLLBACK TO sp_charge_usage;
        RAISE_APPLICATION_ERROR(
            -20016,
            'Insufficient balance (' || l_account_rec.current_balance || ') for energy charge of ' || l_charge || '.'
        );
    WHEN NO_DATA_FOUND THEN
        ROLLBACK TO sp_charge_usage;
        RAISE_APPLICATION_ERROR(
            -20001,
            'Prepaid account ID ' || p_account_id || ' was not found.'
        );
    WHEN OTHERS THEN
        ROLLBACK TO sp_charge_usage;
        RAISE_APPLICATION_ERROR(
            -20099,
            'Energy charge failed: ' || SQLERRM
        );
END prc_charge_energy_usage;
/

SHOW ERRORS PROCEDURE prc_charge_energy_usage;
