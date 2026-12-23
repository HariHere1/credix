create or replace function private.assign_student_academic_cycle()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  select ac.id into new.academic_cycle_id
  from public.academic_cycles ac
  where ac.is_active and ac.batch_start_year=new.batch_start_year and ac.batch_end_year=new.batch_end_year
  limit 1;
  return new;
end; $$;

-- Ignore attempts to map students to a draft/inactive cycle. Editing an
-- inactive rule set must not move a cohort away from its currently active one.
drop trigger if exists students_keep_active_cycle on public.students;
create trigger students_keep_active_cycle
  before update of academic_cycle_id on public.students
  for each row execute function private.assign_student_academic_cycle();
