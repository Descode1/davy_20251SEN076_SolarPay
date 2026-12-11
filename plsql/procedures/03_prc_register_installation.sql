-- ============================================================
-- File: 03_prc_register_installation.sql
-- Project: SolarPay - PAYG Solar Energy Management System
-- Student: Sugira Armel Davy
-- Student ID: 20251SEN076
-- Group: B
-- Course: INSY 8311 - Database Development with PL/SQL
-- Database: Oracle Database 21c
-- Description: Atomic onboarding procedure that creates a solar
--              installation and its linked prepaid account
--              (plus optional opening TOP_UP) in one unit.
-- ============================================================

CREATE OR REPLACE PROCEDURE prc_register_installation (
    p_customer_id     IN  installations.customer_id%TYPE,
    p_system_id       IN  installations.system_id%TYPE,
    p_address         IN  installations.installation_address%TYPE,
    p_initial_balance IN  prepaid_accounts.current_balance%TYPE,
    p_account_number  IN  prepaid_accounts.account_number%TYPE,
    p_installation_id OUT installations.installation_id%TYPE,
    p_account_id      OUT prepaid_accounts.account_id%TYPE
)
IS
    c_inst_completed CONSTANT installations.installation_status%TYPE := 'COMPLETED';
    c_acct_active    CONSTANT prepaid_accounts.account_status%TYPE := 'ACTIVE';
    c_acct_suspended CONSTANT prepaid_accounts.account_status%TYPE := 'SUSPENDED';
    c_tx_topup       CONSTANT account_transactions.transaction_type%TYPE := 'TOP_UP';

    l_inst_id        installations.installation_id%TYPE;
    l_acct_id        prepaid_accounts.account_id%TYPE;
    l_tx_id          account_transactions.transaction_id%TYPE;
    l_acct_status    prepaid_accounts.account_status%TYPE;

    e_invalid_address EXCEPTION;
    e_fk_violation    EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_fk_violation, -2291);
BEGIN
    SAVEPOINT sp_register_installation;

    IF TRIM(p_address) IS NULL THEN
        RAISE e_invalid_address;
    END IF;

    SELECT NVL(MAX(installation_id), 0) + 1
    INTO l_inst_id
    FROM installations;

    INSERT INTO installations (
        installation_id,
        customer_id,
        system_id,
        installation_date,
        installation_address,
        installation_status
    )
    VALUES (
        l_inst_id,
        p_customer_id,
        p_system_id,
        TRUNC(SYSDATE),
        TRIM(p_address),
        c_inst_completed
    );

    SELECT NVL(MAX(account_id), 0) + 1
    INTO l_acct_id
    FROM prepaid_accounts;

    l_acct_status := CASE
        WHEN NVL(p_initial_balance, 0) > 0 THEN c_acct_active
        ELSE c_acct_suspended
    END;

    -- Inserting into prepaid_accounts validates current_balance >= 0 and unique account_number.
    INSERT INTO prepaid_accounts (
        account_id,
        installation_id,
        account_number,
        current_balance,
        account_status,
        activation_date
    )
    VALUES (
        l_acct_id,
        l_inst_id,
        TRIM(p_account_number),
        p_initial_balance,
        l_acct_status,
        TRUNC(SYSDATE)
    );

    IF p_initial_balance > 0 THEN
        SELECT NVL(MAX(transaction_id), 0) + 1
        INTO l_tx_id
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
            l_tx_id,
            l_acct_id,
            c_tx_topup,
            p_initial_balance,
            SYSDATE,
            'CASH',
            'INIT-' || l_acct_id,
            'Opening prepaid deposit on installation registration'
        );
    END IF;

    p_installation_id := l_inst_id;
    p_account_id := l_acct_id;

EXCEPTION
    WHEN e_invalid_address THEN
        ROLLBACK TO sp_register_installation;
        RAISE_APPLICATION_ERROR(
            -20017,
            'Installation address cannot be empty.'
        );
    WHEN e_fk_violation THEN
        ROLLBACK TO sp_register_installation;
        RAISE_APPLICATION_ERROR(
            -20015,
            'Referenced customer ID (' || p_customer_id || ') or solar system ID (' || p_system_id || ') does not exist.'
        );
    WHEN DUP_VAL_ON_INDEX THEN
        ROLLBACK TO sp_register_installation;
        RAISE_APPLICATION_ERROR(
            -20003,
            'Prepaid account number ' || p_account_number || ' is already in use.'
        );
    WHEN OTHERS THEN
        ROLLBACK TO sp_register_installation;
        RAISE_APPLICATION_ERROR(
            -20099,
            'Installation registration failed (rolled back): ' || SQLERRM
        );
END prc_register_installation;
/

SHOW ERRORS PROCEDURE prc_register_installation;
