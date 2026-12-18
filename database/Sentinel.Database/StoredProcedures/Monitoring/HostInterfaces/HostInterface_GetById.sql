CREATE PROCEDURE [monitoring].[HostInterface_GetById]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        [Id],
        [HostId],
        [CredentialId],
        [Address],
        [Port],
        [InterfaceType],
        [IsPrimary]
    FROM [monitoring].[HostInterfaces]
    WHERE [Id] = @Id;
END;
GO