-- Supporting indexes for foreign keys introduced by the social and moderation migration.
-- These indexes improve joins, cascades, and user-scoped lookups as the platform grows.
create index if not exists admin_action_log_admin_id_idx on public.admin_action_log(admin_id);
create index if not exists admin_action_log_report_id_idx on public.admin_action_log(report_id);
create index if not exists conversations_user_two_idx on public.conversations(user_two);
create index if not exists direct_messages_conversation_id_idx on public.direct_messages(conversation_id);
create index if not exists direct_messages_sender_id_idx on public.direct_messages(sender_id);
create index if not exists friend_requests_recipient_id_idx on public.friend_requests(recipient_id);
create index if not exists friend_requests_requester_id_idx on public.friend_requests(requester_id);
create index if not exists friendships_user_two_idx on public.friendships(user_two);
create index if not exists match_result_history_changed_by_idx on public.match_result_history(changed_by);
create index if not exists platform_reports_reporter_id_idx on public.platform_reports(reporter_id);
create index if not exists platform_reports_resolved_by_idx on public.platform_reports(resolved_by);
create index if not exists user_blocks_blocked_id_idx on public.user_blocks(blocked_id);
