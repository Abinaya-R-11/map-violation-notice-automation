create database if not exists map_analytics_db;
use map_analytics_db;

show variables like "secure_file_priv";

drop table if exists sku_table;
create table sku_table (
PN varchar(50),
sku varchar(50),
primary key(PN,sku)
);

load data infile "C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/sku_table.csv"
into table sku_table
fields terminated by ","
enclosed by '"'
lines terminated by"\r\n"
ignore 1 rows
(PN,sku);

drop table if exists pl_table;
create table pl_table (
PL varchar(100),
sku varchar(50),
sub_category varchar(100),
primary key(sku,PL)
);

drop table if exists seller_mapping_table;
create table seller_mapping_table (
seller_name varchar(150),
homologated_name varchar(150),
primary key (seller_name,homologated_name)
);

drop table if exists price_list_table;
create table price_list_table (
PL varchar(100),
sku varchar(50),
MAP decimal(10,2),
MAP_usd decimal(10,2),
LPP decimal(10,2),
primary key (sku,PL)
);

drop table if exists category_mapping_table;
create table category_mapping_table (
category varchar(100),
sub_category varchar(100),
PL varchar(100),
sku varchar(50)
);

drop table if exists promotion_table;
create table promotion_table (
PL varchar(100),
sku varchar(50),
season varchar(100),
promotion decimal(10,2),
primary key (sku)
);

load data infile "C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/pl_table.csv"
into table pl_table
fields terminated by ","
enclosed by '"'
lines terminated by "\r\n"
ignore 1 rows
(PL,sku,sub_category);

load data infile "C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/seller_mapping_table.csv"
into table seller_mapping_table
fields terminated by ","
enclosed by '"'
lines terminated by "\r\n"
ignore 1 rows
(seller_name,homologated_name);

load data infile "C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/price_list_table_new_2.csv"
into table price_list_table
fields terminated by ","
enclosed by '"'
lines terminated by "\r\n"
ignore 1 rows
(PL,sku,MAP,MAP_usd,LPP);

load data infile "C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/category_mapping_table.csv"
into table category_mapping_table
fields terminated by ","
enclosed by '"'
lines terminated by "\r\n"
ignore 1 rows
(category,sub_category,PL,sku);

load data infile "C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/promotion_table_new.csv"
into table promotion_table
fields terminated by ","
enclosed by '"'
lines terminated by "\r\n"
ignore 1 rows
(PL,sku,season,promotion);

drop table if exists seller_data;
create table seller_data (
sku varchar(50),
marketplace varchar(100),
seller_name varchar(200),
region varchar(50),
adv_price decimal(10,2),
screenshot text,
live_link text,
last_time_collected date);

load data infile "C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/Seller_data.csv"
into table seller_data
fields terminated by ","
enclosed by '"'
lines terminated by "\r\n"
ignore 1 rows
(SKU,Marketplace,Seller_name,region,adv_price,Screenshot,live_link,last_time_collected);

select count(*) from seller_data;

drop table if exists price_monitoring_table;

create table price_monitoring_table as
select
s.sku,
s.last_time_collected as violation_date,
p.PL,
cm.category,
cm.sub_category,
s.region,
s.marketplace,
s.seller_name,
sm.homologated_name,
p.MAP_usd as MAP_price,
p.LPP,
s.adv_price as advertised_price,
pr.season,
pr.promotion as promotional_price

from seller_data s
inner join price_list_table p
on s.sku = p.sku
left join category_mapping_table cm
on p.PL = cm.PL
left join seller_mapping_table sm
on s.seller_name = sm.seller_name
left join promotion_table pr
on s.sku = pr.sku;

select count(*) from price_monitoring_table;

drop table if exists violation_table;

create table violation_table as
select
pm.sku,
pm.violation_date,
pm.PL,
pm.category,
pm.sub_category,
pm.region,
pm.marketplace,
pm.seller_name,
pm.homologated_name,
pm.MAP_price,
pm.LPP,
pm.advertised_price,
pm.season,
pm.promotional_price,
case
when pm.promotional_price is not null then pm.promotional_price
else pm.LPP
end as minimum_allowed_price,
(case
when pm.promotional_price is not null then pm.promotional_price
else pm.LPP
end) - pm.advertised_price as violation_amount,
case
when pm.promotional_price is not null and pm.promotional_price < pm.LPP
then 'Promotional price below LPP'
when pm.advertised_price < pm.LPP
then 'Advertised price below LPP'
end as violation_type,
s.screenshot,
s.live_link
from price_monitoring_table pm
left join promotion_table pr
on pm.sku = pr.sku
left join seller_data s
on pm.sku = s.sku
and pm.seller_name = s.seller_name
and pm.violation_date = s.last_time_collected
where
(pm.promotional_price is not null and pm.promotional_price < pm.LPP)
or (pm.promotional_price is null and pm.advertised_price < pm.LPP);

select count(*) from violation_table;

select 
violation_type,
count(*) as total_violations
from violation_table
group by violation_type;