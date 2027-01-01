if (${input$entity} instanceof ${(field$element)?replace("CUSTOM:", "")}Entity animatable)
	animatable.setBoneVisible(${input$bones}, ${input$visible}, ${field$children?lower_case});