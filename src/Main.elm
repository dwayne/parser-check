module Main exposing (main)

import Html as H exposing (Html)
import Html.Attributes as HA
import Parser.Advanced as P exposing ((|.), (|=))


main : Html msg
main = view


type Issue41Problem
    = I41_ExpectingNumber
    | I41_InvalidNumber
    | I41_NoFloats


issue41Answer : Bool
issue41Answer =
    let
        result =
            P.run
                (P.number
                    { int = Ok identity
                    , hex = Err I41_InvalidNumber
                    , octal = Err I41_InvalidNumber
                    , binary = Err I41_InvalidNumber
                    , float = Err I41_NoFloats
                    , invalid = I41_InvalidNumber
                    , expecting = I41_ExpectingNumber
                    }
                )
                "1.5"
                |> Result.mapError (List.map .problem)
    in
    result == Err [ I41_NoFloats ]


issue53Answer1 : Bool
issue53Answer1 =
    let
        result =
            P.run
                (P.succeed Tuple.pair
                    |. P.chompUntil (P.Token "42" ())
                    |= P.getOffset
                    |= P.getPosition
                )
                "Is 42 the answer?"
    in
    result == Ok ( 3, ( 1, 4 ) )


issue53Answer2 : Bool
issue53Answer2 =
    let
        result =
            P.run
                (P.succeed Tuple.pair
                    |. P.chompUntilEndOr "\n"
                    |= P.getOffset
                    |= P.getPosition
                )
                "abc\ndef"
    in
    result == Ok ( 3, ( 1, 4 ) )


view : Html msg
view =
    H.div []
        [ H.h1 [] [ H.text "Check dwayne/parser" ]
        , H.ul []
            [ H.li [] [ H.text <| "number reports the float handler's own problem: " ++ boolToString issue41Answer ]
            , H.li [] [ H.text <| "chompUntil leaves row/col at the start of the match: " ++ boolToString issue53Answer1 ]
            , H.li [] [ H.text <| "chompUntilEndOr leaves row/col at the start of the match: " ++ boolToString issue53Answer2 ]
            ]
        , H.p []
            [ H.text "Go to "
            , H.a [ HA.href "https://github.com/dwayne/parser/pull/1" ] [ H.text "Chomp the backlog" ]
            , H.text " to see all the fixes."
            ]
        ]


boolToString : Bool -> String
boolToString b =
    if b then
        "True"

    else
        "False"
