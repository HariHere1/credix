create or replace function private.assign_student_academic_cycle()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  select ac.id into new.academic_cycle_id
  from public.academic_cycles ac
  where ac.is_active and ac.batch_start_year=new.batch_start_year and ac.batch_end_year=new.batch_end_year
  limit 1;
  return new;
end; $$;

revoke all on function private.assign_student_academic_cycle() from public,anon,authenticated;
drop trigger if exists students_assign_academic_cycle on public.students;
create trigger students_assign_academic_cycle
  before insert or update of batch_start_year,batch_end_year on public.students
  for each row execute function private.assign_student_academic_cycle();
