# УЧЕБНЫЙ ПРИМЕР. Адаптируйте версию .NET под вашу сборку TMS.
# По руководству 2.1.2 текущие сборки TMS требуют .NET 10
# (для сборок _selfcontained runtime уже включён в поставку — тогда базовый
# образ можно взять минимальный, например ubuntu:24.04, и запускать бинарь без dotnet).
#
# Если есть исходники — используйте multi-stage build (sdk + aspnet).
# Если только опубликованные файлы — достаточно runtime-стадии.

FROM mcr.microsoft.com/dotnet/aspnet:10.0 AS runtime
WORKDIR /app

# Копируем опубликованные файлы TMS (распакованный архив)
COPY ./publish/ ./

# Порт, который слушает приложение (по умолчанию 5000 для ASP.NET Core)
ENV ASPNETCORE_URLS=http://+:5000
ENV ASPNETCORE_ENVIRONMENT=Production
EXPOSE 5000

# Имя DLL — проверьте в своём архиве TMS (может быть TMS.WebUI.dll или иное).
# Для self-contained сборки замените на прямой запуск бинаря:
#   ENTRYPOINT ["./TMS.WebUI"]
ENTRYPOINT ["dotnet", "TMS.WebUI.dll"]
