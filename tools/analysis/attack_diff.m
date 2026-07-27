clc;
clear all;
close all;

file_base_ttc = 'log_20260112_200658_TTC_0.50_None_Close_Trans_Static.csv';
file_base_etc = 'log_20260112_200209_Static_ETC_0.50_None_Close_Trans_Static.csv';

file_ttc_zoh = 'log_20260220_001908_TTC_0.35_Information_Loss_Close_Trans_Static.csv';
file_etc_zoh = 'log_20260220_001947_Static_ETC_0.35_Information_Loss_Close_Trans_Static.csv';
file_etc_luen = 'log_20260220_002002_Static_ETC_0.35_Information_Loss_Open_Trans_Static.csv';

plot_info_loss_n_compare(file_ttc_zoh, file_etc_zoh, file_etc_luen, 1)
% plot_info_loss_diff(file_base_ttc, file_ttc_zoh, file_base_etc, file_etc_zoh, file_etc_luen, 1)