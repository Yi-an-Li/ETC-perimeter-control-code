function [ ] = Generate_demand( tm1, tm2, tm3, tm4,tf,q_ub)



global q

q_simu = zeros(4,tf);


for i=1:4
    for t=1:1:tf
        if t<=tm1(i)   % pre peak stable
            q_simu(i,t)=q(i);

        elseif t>=tm1(i)&&t<=tm2(i)    % loading
            q_simu(i,t)=q(i)+(q_ub(i)-q(i))/(tm2(i)-tm1(i))*(t-tm1(i));

        elseif t>=tm2(i)&&t<=tm3(i)  % peak hour
            q_simu(i,t)=q_ub(i);

        elseif t>=tm3(i)&&t<=tm4(i)    % unloading
            q_simu(i,t)=q(i)+(q_ub(i)-q(i))/(tm4(i)-tm3(i))*(tm4(i)-t);
 
        else % post peak stable
            q_simu(i,t)=q(i);
        end
    end
end

q=q_simu;



% q_initial=0.5;
% q_max=q;
%
% t_rise=3000;
% t_decrease=5000;
%
% q_simu=zeros(tf,4);
%
% for i=1:4
%     a=q_initial: (q_max(i)-q_initial)/t_rise: q_max(i) ;
%     q_simu(1:t_rise+1,i)=a;
%
%     q_simu(t_rise+2:end-t_decrease-1,i)=q_max(i) ;
%
%     b= q_max(i): (q_initial-q_max(i))/t_decrease: q_initial;
%     q_simu(end-t_decrease:end,i)=b;
%
% end


end

