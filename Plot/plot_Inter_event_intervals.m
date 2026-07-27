function  plot_Inter_event_intervals(controller)


global ETC TTC dt;

if controller == "Static_ETC"
    controller_data = ETC;
elseif controller == "TTC"
    controller_data = TTC;
else
    return;
end

if controller_data.Mode == 'Sync'
    figure('Name','Intervals','NumberTitle','off');
    grid on;
    box on;
    aa=plot(diff(controller_data.trigger_time*dt));
    % display(controller_data.trigger_time*dt)
    set(aa,'Color',[0.5 0.7 0.9],'LineStyle','-',...
        'Marker','o',...
        'Markersize',3,'MarkerEdgeColor',[1 0 1])
    axis auto
    xlabel('hitting times');
    ylabel('Inter-event intervals (sec)');
    title('Inter-event times between each trigger');

elseif controller_data.Mode == 'Asyn'
    figure('Name','Intervals','NumberTitle','off');
    grid on;
    box on;
    hold on
    aa=plot(diff(controller_data.trigger_time{1}*dt), 'r');
    display(controller_data.trigger_time*dt)
    set(aa,'LineStyle','-',...
        'Marker','o',...
        'Markersize',8,'MarkerEdgeColor',[1 0 1])

    bb=plot(diff(controller_data.trigger_time{2}*dt),'b');
    set(bb,'LineStyle','-',...
        'Marker','o',...
        'Markersize',8,'MarkerEdgeColor',[1 0 1])

    axis auto
    xlabel('hitting times');
    ylabel('Inter-event intervals (sec)');
    title('Inter-event times between each trigger');
    legend('region 1', 'region 2')

end
end