import Rice.PauseMenu.PauseMenuSingleton;
const FConsoleVariable CVar_STTFontSize("Haze.SpeechToTextFontSize", 0);
const FConsoleVariable CVar_STTDebugChat("Haze.STTDebugChat", 0);

class UAccessibilityChatWidgetRowInfo
{
	UAccessibilityChatWidgetRowInfo(FText Text, int InFontSize)
	{
		ChatText = Text;
		FontSize = InFontSize;
	}

	UPROPERTY()
	FText ChatText;
	UPROPERTY()
	int FontSize = 0;
}

struct FChatLineData
{
	FText DisplayText;
	float Lifetime = 0.0f;
	bool bVisible = true;
}

class UAccessibilityChatWidget : UHazeUserWidget
{
	UPROPERTY()
	UListView ChatListView;

	const int MAX_ROWS = 10;
	const float ROW_TIME = 10.0f;

	bool bBrowseMode = false;

	private TArray<FChatLineData> ChatLines;
	private bool bViewDirty = true;
	private int CurrentFontSize = 0;
	private double NextDebugChatMessage = 0.0;
	private double LastBrowseInput = 0.0;
	private int DebugChatNumber = 0;

	UFUNCTION(BlueprintOverride)
	void Construct()
	{
		UPauseMenuSingleton::Get().ChatWidget = this;
		ApplyCasualChatStyle();
	}

	UFUNCTION(BlueprintOverride)
	void Destruct()
	{
		UPauseMenuSingleton::Get().ChatWidget = nullptr;
	}

	UFUNCTION(BlueprintOverride)
	void Tick(FGeometry Geom, float Timer)
	{
		ApplyCasualChatStyle();

		for (auto Line : ChatLines)
		{
			Line.Lifetime += Timer;
			if (Line.bVisible && Line.Lifetime >= ROW_TIME)
			{
				Line.bVisible = false;
				bViewDirty = true;
			}
		}

		UpdateRows();

		if (CurrentFontSize != CVar_STTFontSize.GetInt())
		{
			CurrentFontSize = CVar_STTFontSize.GetInt();
			bViewDirty = true;
		}

		if (Lobby::GetLobby() == nullptr && ChatLines.Num() != 0)
		{
			ChatLines.Empty();
			bViewDirty = true;
		}

		if (bViewDirty)
			UpdateView();

		if (bBrowseMode)
		{
			if (ChatListView.DistanceFromBottom <= 0.001f)
			{
				if (LastBrowseInput < Time::PlatformTimeSeconds - 5.0)
					StopBrowseMode();
			}
			else
			{
				if (LastBrowseInput < Time::PlatformTimeSeconds - 30.0)
					StopBrowseMode();
			}
		}
	}

	bool BrowseInput(FAnalogInputEvent Event)
	{
		if (Event.Key == EKeys::Gamepad_RightY)
		{
			if (FMath::Abs(Event.AnalogValue) > 0.1f)
			{
				if (!bBrowseMode)
					SwitchToBrowseMode();

				ChatListView.ScrollOffset = ChatListView.ScrollOffset + (Event.AnalogValue * -10.f * Time::UndilatedWorldDeltaSeconds);
				LastBrowseInput = Time::PlatformTimeSeconds;
			}
		}
		return false;
	}

	void SwitchToBrowseMode()
	{
		bBrowseMode = true;
		UpdateView();
	}

	void StopBrowseMode()
	{
		bBrowseMode = false;
		UpdateView();
	}

	void CanNoLongerBrowse()
	{
		StopBrowseMode();
	}

	// Casual mode: push a plain message into the on-screen chat list
	void AddCasualMessage(FString Message)
	{
		FChatLineData NewLine;
		NewLine.DisplayText = FText::FromString(Message);
		NewLine.Lifetime = 0;
		ChatLines.Add(NewLine);
		bViewDirty = true;
	}

	// Casual mode: replace the whole list with a title plus three status lines.
	// Casual mode: wipe the casual lines when the pause menu closes
	void ClearCasualMessages()
	{
		ChatLines.Reset();
		bViewDirty = true;
	}

	void SetCasualStatusMessages(FString Title, FString L1, FString L2, FString L3)
	{
		ChatLines.Reset();

		FChatLineData Head;
		Head.DisplayText = FText::FromString(Title);
		Head.Lifetime = 0;
		ChatLines.Add(Head);

		FChatLineData A;
		A.DisplayText = FText::FromString(L1);
		A.Lifetime = 0;
		ChatLines.Add(A);

		FChatLineData B;
		B.DisplayText = FText::FromString(L2);
		B.Lifetime = 0;
		ChatLines.Add(B);

		FChatLineData C;
		C.DisplayText = FText::FromString(L3);
		C.Lifetime = 0;
		ChatLines.Add(C);

		bViewDirty = true;
	}

	// Casual mode style: the accessibility chat widget ships with a black
	// subtitle backdrop baked into its Blueprint. Remove that backdrop and
	// recolor the text so the status blends with the game's warm UI instead
	// of looking like an accessibility overlay.
	UWidget GetCasualChatRoot()
	{
		UWidget Current = ChatListView;
		while (Current != nullptr)
		{
			UWidget ParentWidget = Current.GetParent();
			if (ParentWidget == nullptr)
				return Current;
			Current = ParentWidget;
		}
		return Current;
	}

	// Warm cream-gold that matches the game's UI palette (0xffffe0a0 as RGBA).
	FSlateColor GetCasualTextSlateColor() const
	{
		FSlateColor Color;
		Color.SpecifiedColor = FLinearColor(1.f, 0.878f, 0.628f, 1.f);
		Color.ColorUseRule = ESlateColorStylingMode::UseColor_Specified;
		return Color;
	}

	void StyleCasualTree(UWidget InWidget)
	{
		if (InWidget == nullptr)
			return;

		UImage Img = Cast<UImage>(InWidget);
		if (Img != nullptr)
		{
			Img.SetRenderOpacity(0.f);
		}
		else
		{
			UBorder Border = Cast<UBorder>(InWidget);
			if (Border != nullptr)
				Border.SetBrushColor(FLinearColor(0.f, 0.f, 0.f, 0.f));
		}

		UTextBlock Txt = Cast<UTextBlock>(InWidget);
		if (Txt != nullptr)
			Txt.SetColorAndOpacity(GetCasualTextSlateColor());

		UPanelWidget Panel = Cast<UPanelWidget>(InWidget);
		if (Panel != nullptr)
		{
			for (auto Child : Panel.GetAllChildren())
				StyleCasualTree(Child);
		}
	}

	void ApplyCasualChatStyle()
	{
		if (ChatListView == nullptr)
			return;

		// Walk the container tree and make any image/border backdrop invisible,
		// and tint the reachable text with the warm game-style color. Re-run
		// each tick so rows created after the first frame are styled too.
		UWidget Root = GetCasualChatRoot();
		if (Root != nullptr)
			StyleCasualTree(Root);
	}

	void UpdateRows()
	{
		TArray<FString> NewLines;
		Online::GetNewTranscribedTexts(NewLines);

		if (CVar_STTDebugChat.GetInt() != 0)
		{
			// Send chat messages periodically in debug mode
			if (Time::PlatformTimeSeconds >= NextDebugChatMessage)
			{
				NextDebugChatMessage = Time::PlatformTimeSeconds + FMath::RandRange(1.f, 3.f);

				switch (FMath::RandRange(0, 3))
				{
					case 0: NewLines.Add("Hello World!"); break;
					case 1: NewLines.Add("Affirmative"); break;
					case 2: NewLines.Add("Did you see that ludicrous display last night?"); break;
					case 3: NewLines.Add("Test Message Test Message Test Message Test Message Test Message Test Message Test Message"); break;
				}

				NewLines[NewLines.Num()-1] = "" + (DebugChatNumber++) + " - " + NewLines[NewLines.Num()-1];
			}
		}

		for (FString Line : NewLines)
		{
			FChatLineData NewLine;
			NewLine.DisplayText = FText::FromString(Line);
			NewLine.Lifetime = 0;
			ChatLines.Add(NewLine);
		}

		// Only keep the latest 200 chat lines
		while (ChatLines.Num() > 200)
			ChatLines.RemoveAt(0);

		if (NewLines.Num() > 0)
			bViewDirty = true;
	}

	void UpdateView()
	{
		TArray<UObject> ViewRows;
		ViewRows.Reserve(MAX_ROWS);

		int LineIndex = 0;
		if (!bBrowseMode)
			LineIndex = FMath::Max(ChatLines.Num() - 5, 0);

		for (int Count = ChatLines.Num(); LineIndex < Count; ++LineIndex)
		{
			if (ChatLines[LineIndex].bVisible || bBrowseMode)
				ViewRows.Add(UAccessibilityChatWidgetRowInfo(ChatLines[LineIndex].DisplayText, CurrentFontSize));
			else
				continue;
		}

		bool bWasAtBottom = ChatListView.DistanceFromBottom <= 0.001f;
		ChatListView.SetVisibility(
			(ViewRows.Num() == 0) ? ESlateVisibility::Collapsed : ESlateVisibility::HitTestInvisible
		);
		ChatListView.SetListItems(ViewRows);

		if (!bBrowseMode)
		{
			ChatListView.SetScrollbarVisibility(ESlateVisibility::Hidden);
			ChatListView.ScrollToBottom();
		}
		else
		{
			ChatListView.SetScrollbarVisibility(ESlateVisibility::Visible);
			if (bWasAtBottom)
				ChatListView.ScrollToBottom();
		}
		
		bViewDirty = false;
	}

}