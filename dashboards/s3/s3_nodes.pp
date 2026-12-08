
node "s3_bucket" {
  category = category.s3_bucket

  sql = <<-EOQ
    select
      arn as id,
      title as title,
      jsonb_build_object(
        'Name', name,
        'ARN', arn,
        'Account ID', account_id,
        'Region', region
      ) as properties
    from
      aws_s3_bucket
    where
      arn = any($1);
  EOQ

  param "s3_bucket_arns" {}
}


node "s3_bucket_acl_grantee" {
  category = category.s3_bucket_acl_grantee

  sql = <<-EOQ
    select distinct on (coalesce(g -> 'Grantee' ->> 'URI', g -> 'Grantee' ->> 'ID'))
      'acl:' || coalesce(g -> 'Grantee' ->> 'URI', g -> 'Grantee' ->> 'ID') as id,
      case
        when g -> 'Grantee' ->> 'Type' = 'Group' then split_part(g -> 'Grantee' ->> 'URI', '/', 6)
        when g -> 'Grantee' ->> 'ID' = b.acl -> 'Owner' ->> 'ID' then 'Bucket owner'
        else coalesce(g -> 'Grantee' ->> 'DisplayName', left(g -> 'Grantee' ->> 'ID', 12) || '...')
      end as title,
      jsonb_strip_nulls(jsonb_build_object(
        'Grantee Type', g -> 'Grantee' ->> 'Type',
        'Grantee ID', g -> 'Grantee' ->> 'ID',
        'Grantee URI', g -> 'Grantee' ->> 'URI'
      )) as properties
    from
      aws_s3_bucket as b,
      jsonb_array_elements(b.acl -> 'Grants') as g
    where
      b.arn = any($1);
  EOQ

  param "s3_bucket_arns" {}
}

node "s3_bucket_policy_principal_aws" {
  category = category.account

  sql = <<-EOQ
    select distinct on (p)
      p as id,
      case
        when p = '*' then '*'
        else concat(split_part(p, ':', 5), ':', split_part(p, ':', 6))
      end as title,
      jsonb_build_object(
        'ARN', p,
        'Principal Type', 'AWS'
      ) as properties
    from
      aws_s3_bucket as b,
      jsonb_array_elements(b.policy_std -> 'Statement') as s,
      jsonb_array_elements_text(s -> 'Principal' -> 'AWS') as p
    where
      b.arn = any($1)
      and s ->> 'Effect' = 'Allow';
  EOQ

  param "s3_bucket_arns" {}
}

node "s3_bucket_policy_principal_service" {
  category = category.iam_service_principal

  sql = <<-EOQ
    select distinct on (p)
      p as id,
      p as title,
      jsonb_build_object(
        'ARN', p,
        'Principal Type', 'Service'
      ) as properties
    from
      aws_s3_bucket as b,
      jsonb_array_elements(b.policy_std -> 'Statement') as s,
      jsonb_array_elements_text(s -> 'Principal' -> 'Service') as p
    where
      b.arn = any($1)
      and s ->> 'Effect' = 'Allow';
  EOQ

  param "s3_bucket_arns" {}
}
