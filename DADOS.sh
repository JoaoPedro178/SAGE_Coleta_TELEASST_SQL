#!/bin/bash

psql -U postgres -d bhceleo_rtnp_sage -c "\copy (\
WITH variaveis AS (\
	SELECT\
	(date_trunc('month', now()) - interval '1 year')::date AS data_inicio,\
	(date_trunc('month', now()) - interval '1 day')::date AS data_fim,\
	'11536512|12060673' AS pesquisa_bits,\
	'2024-11-01 00:00:00-03'::date AS btepo_entrada_operacao_data,\
	((date_trunc('month', now()) - interval '1 day')::date - '2024-11-01 00:00:00-03'::date) AS btepo_entrada_operacao_dias\
)\
SELECT\
	A.*\
FROM\
	(SELECT (ROW_NUMBER() OVER (ORDER BY h.bh_dthr DESC)) indice,\
		r.descr AS descricao,\
		h.bh_dthr AS data_hora_inicio,\
		h.bh_dthr_fim AS data_hora_fim,\
		(EXTRACT(EPOCH FROM h.bh_dthr_fim) - EXTRACT(EPOCH FROM h.bh_dthr)) AS duracao_da_perda\
	FROM pds_h_com_flags h, pds_r r, variaveis v\
	WHERE r.descr LIKE 'Celeo%'\
		AND h.bh_chave = r.bh_chave\
		AND (h.bh_dthr >=\
			(CASE\
				WHEN (TRIM(UPPER(r.id)) = 'BTEPO' AND btepo_entrada_operacao_dias < 365 )\
				THEN v.btepo_entrada_operacao_data\
				ELSE v.data_inicio\
			END)\
			OR h.bh_dthr_fim >= \
				(CASE\
					WHEN (TRIM(UPPER(r.id)) = 'BTEPO' AND btepo_entrada_operacao_dias < 365 )\
					THEN v.btepo_entrada_operacao_data\
					ELSE v.data_inicio\
				END))\
		AND (h.bh_dthr <= v.data_fim OR h.bh_dthr_fim <= v.data_fim)\
	AND h.estad = 0\
	AND h.estado::text ~ v.pesquisa_bits\
	AND NOT h.bh_variacao = 0\
	ORDER BY duracao_da_perda DESC) A, variaveis v\
	) TO '/home/celeo/CELEO/coleta_tele_assistencia/RESULT/2025-01_dados.csv' WITH CSV HEADER;"

