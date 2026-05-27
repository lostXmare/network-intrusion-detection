CREATE DATABASE IF NOT EXISTS nsl_kdd;

USE nsl_kdd;

DROP TABLE IF EXISTS network_traffic;

CREATE EXTERNAL TABLE network_traffic (
    duration INT,
    protocol_type STRING,
    service STRING,
    flag STRING,
    src_bytes INT,
    dst_bytes INT,
    land DOUBLE,
    wrong_fragment DOUBLE,
    urgent DOUBLE,
    hot DOUBLE,
    num_failed_logins DOUBLE,
    logged_in DOUBLE,
    num_compromised DOUBLE,
    root_shell DOUBLE,
    su_attempted DOUBLE,
    num_root DOUBLE,
    num_file_creations DOUBLE,
    num_shells DOUBLE,
    num_access_files DOUBLE,
    num_outbound_cmds DOUBLE,
    is_host_login DOUBLE,
    is_guest_login DOUBLE,
    count DOUBLE,
    srv_count DOUBLE,
    serror_rate DOUBLE,
    srv_serror_rate DOUBLE,
    rerror_rate DOUBLE,
    srv_rerror_rate DOUBLE,
    same_srv_rate DOUBLE,
    diff_srv_rate DOUBLE,
    srv_diff_host_rate DOUBLE,
    dst_host_count DOUBLE,
    dst_host_srv_count DOUBLE,
    dst_host_same_srv_rate DOUBLE,
    dst_host_diff_srv_rate DOUBLE,
    dst_host_same_src_port_rate DOUBLE,
    dst_host_srv_diff_host_rate DOUBLE,
    dst_host_serror_rate DOUBLE,
    dst_host_srv_serror_rate DOUBLE,
    dst_host_rerror_rate DOUBLE,
    dst_host_srv_rerror_rate DOUBLE,
    label STRING,
    difficulty INT
)
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE
LOCATION '/bigdata/nsl-kdd/input';

SELECT
    CASE WHEN label = 'normal' THEN 'normal' ELSE 'attack' END AS binary_label,
    COUNT(*) AS total_count
FROM network_traffic
GROUP BY CASE WHEN label = 'normal' THEN 'normal' ELSE 'attack' END;

SELECT protocol_type, COUNT(*) AS total_count
FROM network_traffic
GROUP BY protocol_type
ORDER BY total_count DESC;

SELECT label, COUNT(*) AS total_count
FROM network_traffic
WHERE label <> 'normal'
GROUP BY label
ORDER BY total_count DESC
LIMIT 10;
