
---------------------------------------------------------
-- PHÂN TÍCH VINTAGE
---------------------------------------------------------

 -- BƯỚC 1: TẠO BẢNG BASE
IF OBJECT_ID ('TEMP..[##BASE]','U') IS NOT NULL DROP TABLE [##BASE]
SELECT 
       [ID]
  	  ,[STATUS]      
  	  ,[START_DATE]
  	  ,[SNAPSHOT_MONTH]
  	  ,[MOB] = DATEDIFF(MONTH,START_DATE,SNAPSHOT_MONTH)
INTO ##BASE
FROM CREDIT_CARD_RECORD..credit_record


--BƯỚC 2: TÍNH DỮ LIỆU THEO VINTAGE CÓ DPD30+

--TÍNH % CNT KHOẢN VAY CÓ DPD >=30
IF OBJECT_ID ('TEMP..[##VINTAGE]','U') IS NOT NULL DROP TABLE [##VINTAGE]
SELECT
       START_DATE
	  ,MOB
	  ,[CNT_DPD30+] = COUNT(CASE WHEN [STATUS] IN ('1','2','3','4','5') THEN ID END) -- TÍNH TỔNG SỐ THẺ QUÁ HẠN TỪ 30 NGÀY ĐỔ LÊN
	  --,TOTAL_ID_MONTH          = SUM(COUNT(ID))OVER (PARTITION BY START_DATE) -- TÍNH TỔNG SỐ THẺ ĐÃ PHÁT HÀNH TRONG THÁNG
	  --[%BAD_RATE_MONTH & MOB] = [TOTAL_BAD_MONTH & MOB]*100/TOTAL_ID_MONTH    
	  ,[SUM_%DPD30+] = (COUNT(CASE WHEN [STATUS] IN ('1','2','3','4','5') THEN ID END))*1.0/NULLIF(SUM(COUNT(ID))OVER (PARTITION BY START_DATE),0)
INTO ##VINTAGE
FROM ##BASE
GROUP BY START_DATE, MOB
ORDER BY START_DATE, MOB

SELECT * FROM ##VINTAGE

------------------------------------------------------------
--DELIQUENCY 
-----------------------------------------------------------
IF OBJECT_ID ('TEMP..[##BASE2]','U') IS NOT NULL DROP TABLE [##BASE2]
SELECT 
           [ID]
     	  ,[STATUS]
     	  ,[SNAPSHOT_MONTH] 
     	  ,[DEBT_GROUP]     = CASE WHEN STATUS = 'X' THEN '1. No Debt'
                                   WHEN STATUS = 'C' THEN '2. Closed'
                                   WHEN STATUS = '0' THEN '3. 1-29 days'
                                   WHEN STATUS = '1' THEN '4. 30-59 days'
                                   WHEN STATUS = '2' THEN '5. 60-89 days'
							       WHEN STATUS = '3' THEN '6. 90-119 days'
							       WHEN STATUS = '4' THEN '7. 120-149 days'
							       WHEN STATUS = '5' THEN '8. 150+ days'           END
INTO ##BASE2
FROM CREDIT_CARD_RECORD..credit_record

IF OBJECT_ID ('TEMP..[#DELIQUENCY1]','U') IS NOT NULL DROP TABLE [#DELIQUENCY1]
SELECT
       [SNAPSHOT_MONTH] 
	  ,[DEBT_GROUP]
	  ,[CNT_DELIQUENCY]  = COUNT(DISTINCT ID)  
	  ,[%_DELIQUENCY]    = COUNT(DISTINCT ID)*100.0/NULLIF(SUM(COUNT(DISTINCT ID))OVER (PARTITION BY SNAPSHOT_MONTH),0)
INTO ##DELIQUENCY1
FROM ##BASE2
GROUP BY SNAPSHOT_MONTH,DEBT_GROUP
ORDER BY SNAPSHOT_MONTH,DEBT_GROUP

SELECT * FROM ##DELIQUENCY1