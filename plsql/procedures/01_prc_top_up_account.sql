-- ============================================================
-- File: 01_prc_top_up_account.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Procedure to top up a prepaid account, record the
--              TOP_UP transaction, and reactivate SUSPENDED accounts.
-- ============================================================

CREATE OR REPLACE PROCEDURE prc_top_up_account (
    p_account_id        IN     prepaid_accounts.account_id%TYPE,
    p_amount            IN     account_transactions.amount%TYPE,
    p_payment_method    IN     account_transactions.payment_method%TYPE,
    p_payment_reference IN     account_transactions.payment_reference%TYPE,
    p_new_balance       IN OUT prepaid_accounts.current_balance%TYPE,
    p_transaction_id    OUT    account_transactions.transaction_id%TYPE
)
IS
    c_tx_topup        CONSTANT account_transactions.transaction_type%TYPE := 'TOP_UP';
    c_status_active   CONSTANT prepaid_accounts.account_status%TYPE := 'ACTIVE';
    c_status_suspend  CONSTANT prepaid_accounts.account_status%TYPE := 'SUSPENDED';
    c_status_closed   CONSTANT prepaid_accounts.account_status%TYPE := 'CLOSED';
    c_min_topup       CONSTANT account_transactions.amount%TYPE := 1.00;

    l_account_rec     prepaid_accounts%ROWTYPE;
    l_next_tx_id      account_transactions.transaction_id%TYPE;

    e_invalid_amount  EXCEPTION;
    e_account_closed  EXCEPTION;
    e_missing_method  EXCEPTION;
BEGIN
    SAVEPOINT sp_top_up_account;

    IF p_amount IS NULL OR p_amount < c_min_topup THEN
        RAISE e_invalid_amount;
    END IF;

    IF TRIM(p_payment_method) IS NULL THEN
        RAISE e_missing_method;
    END IF;

    -- Lock the target prepaid account row for consistent balance update.
    SELECT *
    INTO l_account_rec
    FROM prepaid_accounts
    WHERE account_id = p_account_id
    FOR UPDATE;

    IF l_account_rec.account_status = c_status_closed THEN
        RAISE e_account_closed;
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
        c_tx_topup,
        p_amount,
        SYSDATE,
        UPPER(TRIM(p_payment_method)),
        NULLIF(TRIM(p_payment_reference), ''),
        'Prepaid account top-up via ' || UPPER(TRIM(p_payment_method))
    );

    p_new_balance := l_account_rec.current_balance + p_amount;

    UPDATE prepaid_accounts
    SET current_balance = p_new_balance,
        account_status = CASE
            WHEN l_account_rec.account_status = c_status_suspend THEN c_status_active
            ELSE l_account_rec.account_status
        END
    WHERE account_id = p_account_id;

    p_transaction_id := l_next_tx_id;

EXCEPTION
    WHEN e_invalid_amount THEN
        ROLLBACK TO sp_top_up_account;
        RAISE_APPLICATION_ERROR(
            -20010,
            'Top-up amount must be at least ' || c_min_topup || '.'
        );
    WHEN e_missing_method THEN
        ROLLBACK TO sp_top_up_account;
        RAISE_APPLICATION_ERROR(
            -20013,
            'Payment method is required for a prepaid top-up.'
        );
    WHEN e_account_closed THEN
        ROLLBACK TO sp_top_up_account;
        RAISE_APPLICATION_ERROR(
            -20014,
            'Cannot top up CLOSED prepaid account ID ' || p_account_id || '.'
        );
    WHEN NO_DATA_FOUND THEN
        ROLLBACK TO sp_top_up_account;
        RAISE_APPLICATION_ERROR(
            -20001,
            'Prepaid account ID ' || p_account_id || ' was not found.'
        );
    WHEN DUP_VAL_ON_INDEX THEN
        ROLLBACK TO sp_top_up_account;
        RAISE_APPLICATION_ERROR(
            -20003,
            'Duplicate payment reference: ' || p_payment_reference || '.'
        );
    WHEN OTHERS THEN
        ROLLBACK TO sp_top_up_account;
        RAISE_APPLICATION_ERROR(
            -20099,
            'Top-up failed: ' || SQLERRM
        );
END prc_top_up_account;
/

SHOW ERRORS PROCEDURE prc_top_up_account;
