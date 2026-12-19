CREATE PROCEDURE [telemetry].[ItemState_Upsert]
    @ItemId BIGINT,
    @CheckAtUtc DATETIME2(7),
    @Status INT,
    @Value FLOAT(53) = NULL,
    @Error NVARCHAR(2048) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Error = NULLIF(TRIM(@Error), N'');

    IF @ItemId IS NULL
        THROW 52001, 'Item identifier is required.', 1;

    IF @CheckAtUtc IS NULL
        THROW 52002, 'Check timestamp is required.', 1;

    IF @Status IS NULL
        OR @Status NOT IN (1, 2, 3)
        THROW 52003, 'Invalid item collection status.', 1;

    IF @Status = 1
        AND @Value IS NULL
        THROW 52004, 'Successful collection requires a value.', 1;

    IF @Status IN (2, 3)
        AND @Value IS NOT NULL
        THROW 52005, 'Failed collection cannot contain a value.', 1;

    IF @Status IN (2, 3)
        AND @Error IS NULL
        THROW 52006, 'Failed collection requires an error description.', 1;

    IF @Status = 1
        AND @Error IS NOT NULL
        THROW 52007, 'Successful collection cannot contain an error.', 1;

    BEGIN TRY

        BEGIN TRANSACTION;

        DECLARE @ValueType INT;

        SELECT
            @ValueType = [ValueType]
        FROM [monitoring].[Items] WITH (HOLDLOCK)
        WHERE [Id] = @ItemId;

        IF @ValueType IS NULL
            THROW 51045, 'Item not found.', 1;

        IF @ValueType = 4
            AND @Status = 1
            THROW 52008, 'Text values are not supported by numeric telemetry.', 1;

        IF @ValueType = 2
            AND @Status = 1
            AND @Value <> FLOOR(@Value)
            THROW 52009, 'Integer item requires an integer value.', 1;

        IF @ValueType = 3
            AND @Status = 1
            AND @Value NOT IN (0, 1)
            THROW 52010, 'Boolean item requires a value of zero or one.', 1;

        DECLARE @ExistingItemId BIGINT;
        DECLARE @LastCheckAtUtc DATETIME2(7);

        SELECT
            @ExistingItemId = [ItemId],
            @LastCheckAtUtc = [LastCheckAtUtc]
        FROM [telemetry].[ItemStates] WITH (UPDLOCK, HOLDLOCK)
        WHERE [ItemId] = @ItemId;

        -- Ignore outdated or repeated collection results.
        IF @ExistingItemId IS NOT NULL
            AND @LastCheckAtUtc IS NOT NULL
            AND @CheckAtUtc <= @LastCheckAtUtc
        BEGIN

            COMMIT TRANSACTION;

            SELECT CAST(0 AS BIT) AS [Applied];

            RETURN;

        END;

        -- Create initial item state.
        IF @ExistingItemId IS NULL
        BEGIN

            INSERT INTO [telemetry].[ItemStates]
            (
                [ItemId],
                [LastValue],
                [LastCheckAtUtc],
                [LastSuccessAtUtc],
                [Status],
                [ConsecutiveFailures],
                [LastError]
            )
            VALUES
            (
                @ItemId,

                CASE
                    WHEN @Status = 1 THEN @Value
                    ELSE NULL
                END,

                @CheckAtUtc,

                CASE
                    WHEN @Status = 1 THEN @CheckAtUtc
                    ELSE NULL
                END,

                @Status,

                CASE
                    WHEN @Status = 1 THEN 0
                    ELSE 1
                END,

                CASE
                    WHEN @Status = 1 THEN NULL
                    ELSE @Error
                END
            );

        END
        ELSE
        BEGIN

            -- Update existing item state.
            UPDATE [telemetry].[ItemStates]
            SET
                [LastValue] =
                    CASE
                        WHEN @Status = 1 THEN @Value
                        ELSE [LastValue]
                    END,

                [LastCheckAtUtc] = @CheckAtUtc,

                [LastSuccessAtUtc] =
                    CASE
                        WHEN @Status = 1 THEN @CheckAtUtc
                        ELSE [LastSuccessAtUtc]
                    END,

                [Status] = @Status,

                [ConsecutiveFailures] =
                    CASE
                        WHEN @Status = 1 THEN 0
                        WHEN [ConsecutiveFailures] = 2147483647
                            THEN 2147483647
                        ELSE [ConsecutiveFailures] + 1
                    END,

                [LastError] =
                    CASE
                        WHEN @Status = 1 THEN NULL
                        ELSE @Error
                    END

            WHERE [ItemId] = @ItemId;

        END;

        COMMIT TRANSACTION;

        SELECT CAST(1 AS BIT) AS [Applied];

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO