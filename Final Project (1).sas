/* Assign SAS library and Set Enviroment */
Libname Project "/home/u64061897/Project";
options mprint symbolgen;

/* Import Raw Data Files */
proc import datafile="/home/u64061897/Project/cars_sales.csv" 
		out=project.cars_raw dbms=csv replace;
	getnames=yes;
run;

proc import datafile="/home/u64061897/Project/car_service.csv" 
		out=project.service_raw dbms=csv replace;
	getnames=yes;
run;

/* Data Cleaning and Transformation */
data project.cars_clean;
	set project.cars_raw(rename=(MSRP=Price));
	where Price > 0;
	length Price_Category $15 Origin_Up $10;
	label Price="Car Price";
	Origin_Up=upcase(Origin);

	if Price >=40000 then
		Price_Category="Luxury";
	else if Price >=25000 then
		Price_Category="Mid-Range";
	else
		Price_Category="Economy";
	keep Make Model Type Origin Origin_Up Price Price_Category MPG_City 
		MPG_Highway;
run;

/* Apply User-Defined Formats */
proc format;
	value $origfmt "ASIA"="Asia" "USA"="United States" "EUROPE"="Europe";
run;

data project.cars_fmt;
	set project.cars_clean;
	format Origin_Up $origfmt.;
run;

/* Sort Data For Processing */
proc sort data=project.cars_fmt;
	by Make;
run;

proc sort data=project.service_raw;
	by Make;
run;

/* Merge Multiple Dataset */
data project.cars_merged;
	merge project.cars_fmt(in=a) project.service_raw(in=b);
	by Make;

	if a;

	/* keep all sales records */
run;

proc sort data=project.cars_merged;
	by Origin_Up Price;
run;

/* Perform By-Group Processing */
data project.bygroup;
	set project.cars_merged;
	by Origin_Up;

	if first.Origin_Up then
		Note="First Record";

	if last.Origin_Up then
		Note="Last Record";
run;

/* Create Summary Data Using PROC SQL */
proc sql;
	create table project.sql_summary as select Origin_Up, avg(Price) as Avg_Price 
		format=dollar10., calculated Avg_Price/1000 as Price_K from 
		project.cars_merged group by Origin_Up order by Avg_Price desc;
quit;

/* Descriptive Statistical Analysis */
ods noproctitle;

proc means data=project.cars_merged mean min max;
	var Price MPG_City MPG_Highway;
run;

ods proctitle;
ods noproctitle;

proc freq data=project.cars_merged;
	tables Origin_Up * Price_Category Service_Rating;
run;

ods proctitle;

/* Generate Tabular Reports */
title "Average Car Price by Region";

proc print data=project.sql_summary;
run;

title;

proc report data=project.sql_summary;
	columns Origin_Up Avg_Price Price_K;
	define Origin_Up / "Region";
	define Avg_Price / "Average Price";
run;

/* Data Visualization Using PROC SGPLOT */
proc sgplot data=project.sql_summary;
	vbar Origin_Up / response=Avg_Price datalabel dataskin=pressed;
	yaxis label="Average Car Price (USD)" grid;
	xaxis label="Car Origin / Region";
	title "Average Car Price by Region";
run;

/* OR */
proc sgplot data=project.sql_summary;
	series x=Origin_Up y=Avg_Price/ datalabel datalabelattrs=(size=9 weight=bold);
	title "Average Car Price Distribution by Region";
run;

/* Data Handling and Timestamping */
data project.final;
	set project.cars_merged;
	Report_Date=today();
	format Report_Date date9. _Character_;
run;

/* Debugging and Log Validation */
data null;
	set project.final;
	put "Car:" Make Model "Price=" Price;
run;

/* Export Output Using ODS */
ods pdf file="/home/u64061897/Automobile_Analysis_Report.pdf";
ods noproctitle;

proc means data=project.final;
	var Price;
run;

ods pdf close;
ods proctitle;