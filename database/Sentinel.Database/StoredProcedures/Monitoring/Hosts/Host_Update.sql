CREATE PROCEDURE [monitoring].[Host_Update]
    @Id BIGINT,
    @Name NVARCHAR(128),
    @DisplayName NVARCHAR(256),
    @Description NVARCHAR(1024),
    @ProxyId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Name = TRIM(@Name);
    SET @DisplayName = TRIM(@DisplayName);
    SET @Description = NULLIF(TRIM(@Description), N'');

    IF @Name IS NULL OR LEN(@Name) = 0
        THROW 51001, 'Host name is required.', 1;

    IF @DisplayName IS NULL OR LEN(@DisplayName) = 0
        THROW 51002, 'Host display name is required.', 1;

    IF @ProxyId IS NOT NULL
        AND NOT EXISTS
        (
            SELECT 1
            FROM [distributed].[Proxies]
            WHERE [Id] = @ProxyId
        )
        THROW 51008, 'Proxy not found.', 1;

    BEGIN TRY

        UPDATE [monitoring].[Hosts]
        SET
            [ProxyId] = @ProxyId,
            [Name] = @Name,
            [DisplayName] = @DisplayName,
            [Description] = @Description
        WHERE [Id] = @Id;

        IF @@ROWCOUNT = 0
            THROW 51006, 'Host not found.', 1;

    END TRY
    BEGIN CATCH

        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 51003, 'A host with this name already exists.', 1;

        IF ERROR_NUMBER() = 547
            THROW 51008, 'Proxy not found.', 1;

        THROW;

    END CATCH;
END;
GO