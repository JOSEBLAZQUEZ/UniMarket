-- Add profile_completed column to users table
-- This tracks if the user has completed their profile setup after registration

alter table public.users 
add column if not exists profile_completed boolean default false;

-- For existing users with full_name, mark as completed
update public.users 
set profile_completed = true 
where full_name is not null and full_name != '';
