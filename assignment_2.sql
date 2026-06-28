-- non-optimized --

EXPLAIN analyse
select *
from (select id,
             name,
             surname,
             count(*) over (partition by client_id) as total_orders,
          opt_orders.order_id                    as latest_order_id,
             opt_products.product_id as product_id,
             description,
             product_category,
             opt_orders.order_date                  as latest_order_date
      from opt_clients
               Join opt_orders
                    ON opt_clients.id = opt_orders.client_id
               Join opt_products
                    ON opt_orders.product_id = opt_products.product_id) as clients_orders
where latest_order_date =
      (select max(opt_orders.order_date)
       from opt_orders
                Join opt_clients
                     ON opt_orders.client_id = opt_clients.id
       where client_id = clients_orders.id);

-- optimized --

create index clients_date_orders_id_idx
    on opt_orders (client_id, order_date);

EXPLAIN ANALYSE
with latest_orders as(
    select distinct on (opt_orders.client_id)
        opt_orders.client_id,
        opt_orders.order_id as latest_order_id,
        opt_orders.order_date AS latest_order
    from opt_orders
    order by opt_orders.client_id, opt_orders.order_date desc, opt_orders.order_id desc
),
    clients_orders as
         (select id,
                 name,
                 surname,
                 opt_orders.order_id,
                 opt_orders.order_date,
                 opt_products.product_id as product_id,
                 product_category,
                 description,
                 count(*) over (partition by opt_orders.client_id) as total_orders
          from opt_clients
                   Join opt_orders
                        ON opt_clients.id = opt_orders.client_id
                   Join opt_products
                        ON opt_orders.product_id = opt_products.product_id)
select clients_orders.id,
       clients_orders.name,
       clients_orders.surname,
       clients_orders.total_orders,
       clients_orders.order_id,
       clients_orders.description,
       clients_orders.product_category,
        latest_orders.latest_order
from clients_orders
JOIN latest_orders
ON clients_orders.order_id = latest_orders.latest_order_id;

