## -- ============================================================
-- PL/SQL PACKAGE
-- ============================================================

SET SERVEROUTPUT ON;

CREATE OR REPLACE PACKAGE aid_pkg AS
    PROCEDURE distribute_aid(
        p_donor_id NUMBER,
        p_person_id NUMBER,
        p_bid NUMBER
    );
END aid_pkg;
/

CREATE OR REPLACE PACKAGE BODY aid_pkg AS

PROCEDURE distribute_aid(
    p_donor_id NUMBER,
    p_person_id NUMBER,
    p_bid NUMBER
)
IS
    v_status VARCHAR2(20);
BEGIN

    SELECT pstatus
    INTO v_status
    FROM people
    WHERE person_id = p_person_id;

    IF v_status = 'Received' THEN
        raise_application_error(-20001,'This person already received aid.');
    END IF;

    INSERT INTO dist
    (
        dist_id,
        donor_id,
        person_id,
        bid,
        dist_date,
        step
    )
    VALUES
    (
        NVL((SELECT MAX(dist_id) FROM dist),0)+1,
        p_donor_id,
        p_person_id,
        p_bid,
        SYSDATE,
        'Pending'
    );

    UPDATE people
    SET pstatus='Received'
    WHERE person_id=p_person_id;

    COMMIT;

    DBMS_OUTPUT.PUT_LINE('Aid allocated successfully.');

EXCEPTION

WHEN NO_DATA_FOUND THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('Person not found.');

WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE(SQLERRM);

END distribute_aid;

END aid_pkg;
/

-- ============================================================
-- PL/SQL TRIGGER
-- ============================================================

CREATE OR REPLACE TRIGGER trg_secure_aid
BEFORE INSERT OR UPDATE OR DELETE
ON dist
FOR EACH ROW

DECLARE
    v_holiday_count NUMBER;
    v_day VARCHAR2(20);

BEGIN

    SELECT COUNT(*)
    INTO v_holiday_count
    FROM holiday
    WHERE TRUNC(hdate)=TRUNC(SYSDATE);

    v_day:=TO_CHAR(SYSDATE,'DAY');

    IF v_day IN
    (
        'MONDAY',
        'TUESDAY',
        'WEDNESDAY',
        'THURSDAY',
        'FRIDAY'
    )
    OR v_holiday_count>0
    THEN

        raise_application_error(
        -20002,
        'Database modification blocked.'
        );

    END IF;

    INSERT INTO audit_log
    VALUES
    (
        NVL((SELECT MAX(log_id) FROM audit_log),0)+1,
        USER,
        SYSDATE,
        'TRANSACTION'
    );

END;
/

-- ============================================================
-- TEST
-- ============================================================

SET SERVEROUTPUT ON;

EXEC aid_pkg.distribute_aid(1,20,100);

SELECT * FROM dist;

SELECT * FROM audit_log;
