whenever sqlerror exit sql.sqlcode
set define off

declare
    n number;
begin
    select count(*) into n from user_sequences
     where sequence_name = 'SEQ_TRIAGE_DETAIL_FEMELLE';
    if n = 0 then
        execute immediate 'create sequence SEQ_TRIAGE_DETAIL_FEMELLE start with 1 increment by 1 nocache nocycle';
    end if;

    select count(*) into n from user_sequences
     where sequence_name = 'SEQ_TRIAGE_DETAIL_MALE';
    if n = 0 then
        execute immediate 'create sequence SEQ_TRIAGE_DETAIL_MALE start with 1 increment by 1 nocache nocycle';
    end if;
end;
/

exit
